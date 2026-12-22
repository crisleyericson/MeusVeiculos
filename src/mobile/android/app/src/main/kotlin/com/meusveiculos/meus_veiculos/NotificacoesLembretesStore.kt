package com.meusveiculos.meus_veiculos

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONObject

/**
 * Estado persistente de autorização de entrega e controle de notificações na
 * camada Android (`SharedPreferences` privado).
 *
 * - Recebe exclusivamente um identificador de escopo local opaco gerado no
 *   dispositivo (`escopoConta`), sem armazenar `issuer`, `subject`, e-mail,
 *   placa, veículo, quilometragem ou título específico do lembrete.
 * - Toda leitura/escrita crítica é sincronizada em um lock compartilhado
 *   ([lock]) entre todas as instâncias (MainActivity, LembreteAlarmeReceiver e
 *   LembreteBootReceiver).
 * - Todas as operações críticas de gravação verificam o retorno booleano de
 *   `SharedPreferences.Editor.commit()` e operam em modo fail-closed caso o
 *   estado de autorização se torne incerto.
 */
class NotificacoesLembretesStore internal constructor(
    private val prefs: SharedPreferences,
) {
    constructor(context: Context) : this(
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE),
    )

    data class RegistroAgendamento(
        val id: Int,
        val escopoConta: String,
        val geracaoSessao: Long,
        val lembreteId: String,
        val criterio: String,
        val estagio: String,
        val dispararEmUtcMs: Long,
        val fusoIana: String,
        val dataAno: Int,
        val dataMes: Int,
        val dataDia: Int,
        val horaMinutos: Int,
        val entregueEmUtcMs: Long,
    )

    data class ResultadoInvalidacao(
        val novaGeracao: Long,
        val idsParaCancelar: List<Int>,
        val persistido: Boolean,
    )

    enum class AcaoAlarmeBloqueado {
        /** ID reutilizado por outra sessão/lembrete: nunca cancelar nem remover. */
        IGNORAR,

        /** Publicação já registrada aguardando sincronização com o Dart: cancelar apenas o alarme, preservar registro. */
        APENAS_CANCELAR_ALARME,

        /** Alarme órfão ou cancelável da mesma sessão/lembrete sem entrega registrada: cancelar alarme e remover registro. */
        CANCELAR_E_REMOVER,
    }

    val escopoAtivo: String
        get() = synchronized(lock) { prefs.getString(KEY_ESCOPO_ATIVO, "") ?: "" }

    val geracaoSessao: Long
        get() = synchronized(lock) { prefs.getLong(KEY_GERACAO_SESSAO, 0L) }

    val autorizado: Boolean
        get() = synchronized(lock) {
            !estadoAutorizacaoIncerto && prefs.getBoolean(KEY_AUTORIZADO, false)
        }

    val limpezaPendente: Boolean
        get() = synchronized(lock) {
            estadoAutorizacaoIncerto || prefs.getBoolean(KEY_LIMPEZA_PENDENTE, false)
        }

    /**
     * Ativa a autorização de entrega para [escopoConta].
     * Retorna a geração persistida (`> 0`) ou `-1L` se `commit()` falhar
     * (comportamento fail-closed).
     */
    fun ativarSessao(escopoConta: String): Long = synchronized(lock) {
        val autorizadoPersistido = prefs.getBoolean(KEY_AUTORIZADO, false)
        val escopoAtual = prefs.getString(KEY_ESCOPO_ATIVO, "") ?: ""
        val geracaoAtual = prefs.getLong(KEY_GERACAO_SESSAO, 0L)
        if (!estadoAutorizacaoIncerto &&
            autorizadoPersistido &&
            escopoAtual == escopoConta &&
            geracaoAtual > 0L
        ) {
            return geracaoAtual
        }

        val novaGeracao = maxOf(geracaoAtual, ultimaGeracaoConhecida) + 1L
        val agendamentos = lerAgendamentosJsonSeguro() ?: JSONObject()
        val idsParaManter = JSONObject()
        val keys = agendamentos.keys()
        while (keys.hasNext()) {
            val k = keys.next()
            val obj = agendamentos.optJSONObject(k) ?: continue
            if (obj.optString("escopoConta") == escopoConta &&
                obj.optLong("geracaoSessao") == novaGeracao
            ) {
                idsParaManter.put(k, obj)
            }
        }
        val ok = prefs.edit()
            .putString(KEY_ESCOPO_ATIVO, escopoConta)
            .putLong(KEY_GERACAO_SESSAO, novaGeracao)
            .putBoolean(KEY_AUTORIZADO, true)
            .putString(KEY_AGENDAMENTOS, idsParaManter.toString())
            .commit()
        if (!ok) {
            estadoAutorizacaoIncerto = true
            return -1L
        }
        ultimaGeracaoConhecida = novaGeracao
        estadoAutorizacaoIncerto = false
        return novaGeracao
    }

    /**
     * Invalida a sessão atual ANTES de qualquer tentativa de cancelamento no
     * AlarmManager/NotificationManager, persistindo `limpezaPendente = true`
     * e incrementando `geracaoSessao` com `commit()` síncrono.
     *
     * Se `commit()` falhar, ativa imediatamente o modo fail-closed em memória
     * (`estadoAutorizacaoIncerto = true`) e tenta persistência mínima de
     * emergência, mas retorna `persistido = false` para que a limpeza nunca
     * seja reportada como concluída.
     */
    fun invalidarSessao(
        escopoAnterior: String?,
        proximoEscopo: String?,
    ): ResultadoInvalidacao = synchronized(lock) {
        val novaGeracao = maxOf(
            prefs.getLong(KEY_GERACAO_SESSAO, 0L),
            ultimaGeracaoConhecida,
        ) + 1L
        ultimaGeracaoConhecida = novaGeracao

        val agendamentos = lerAgendamentosJsonSeguro() ?: JSONObject()
        val idsParaCancelar = linkedSetOf<Int>()
        idsParaCancelar.addAll(obterIdsPendentesLimpezaInterno())
        val keys = agendamentos.keys()
        while (keys.hasNext()) {
            val k = keys.next()
            val obj = agendamentos.optJSONObject(k) ?: continue
            val id = obj.optInt("id", -1)
            if (id in 1..MAX_ID_ANDROID) {
                idsParaCancelar.add(id)
            }
        }

        val emissoes = lerEmissoesJsonSeguro() ?: JSONObject()
        val emissoesRestantes = JSONObject()
        if (escopoAnterior != null) {
            val eKeys = emissoes.keys()
            val prefixo = "$escopoAnterior$SEP"
            while (eKeys.hasNext()) {
                val k = eKeys.next()
                if (!k.startsWith(prefixo)) {
                    emissoesRestantes.put(k, emissoes.optLong(k, 0L))
                }
            }
        }

        val listaIds = idsParaCancelar.toList()
        val temProximo = proximoEscopo != null
        val ok = prefs.edit()
            .putLong(KEY_GERACAO_SESSAO, novaGeracao)
            .putBoolean(KEY_AUTORIZADO, temProximo)
            .putString(KEY_ESCOPO_ATIVO, proximoEscopo ?: "")
            .putBoolean(KEY_LIMPEZA_PENDENTE, true)
            .putString(KEY_AGENDAMENTOS, JSONObject().toString())
            .putString(KEY_EMISSOES, emissoesRestantes.toString())
            .putString(KEY_IDS_PENDENTES_LIMPEZA, listaIds.joinToString(","))
            .commit()

        if (!ok) {
            // Fail-closed imediato em memória e tentativa de escrita mínima de
            // revogação para proteger também contra reinicialização.
            estadoAutorizacaoIncerto = true
            val editorEmergencia = prefs.edit()
                .putLong(KEY_GERACAO_SESSAO, novaGeracao)
                .putBoolean(KEY_AUTORIZADO, false)
                .putString(KEY_ESCOPO_ATIVO, "")
                .putBoolean(KEY_LIMPEZA_PENDENTE, true)
                .putString(KEY_IDS_PENDENTES_LIMPEZA, listaIds.joinToString(","))
            if (!editorEmergencia.commit()) {
                editorEmergencia.apply()
            }
        }

        return ResultadoInvalidacao(
            novaGeracao = novaGeracao,
            idsParaCancelar = listaIds,
            persistido = ok,
        )
    }

    fun obterIdsPendentesLimpeza(): List<Int> = synchronized(lock) {
        obterIdsPendentesLimpezaInterno()
    }

    private fun obterIdsPendentesLimpezaInterno(): List<Int> {
        val bruto = prefs.getString(KEY_IDS_PENDENTES_LIMPEZA, "") ?: ""
        if (bruto.isBlank()) return emptyList()
        return bruto.split(",")
            .mapNotNull { it.trim().toIntOrNull() }
            .filter { it in 1..MAX_ID_ANDROID }
            .distinct()
    }

    fun atualizarIdsPendentesLimpeza(idsPendentes: List<Int>): Boolean = synchronized(lock) {
        val validos = idsPendentes.filter { it in 1..MAX_ID_ANDROID }.distinct()
        val ok = prefs.edit()
            .putBoolean(KEY_LIMPEZA_PENDENTE, true)
            .putString(KEY_IDS_PENDENTES_LIMPEZA, validos.joinToString(","))
            .commit()
        if (!ok) {
            estadoAutorizacaoIncerto = true
        }
        return ok
    }

    fun marcarLimpezaConcluida(): Boolean = synchronized(lock) {
        val ok = prefs.edit()
            .putBoolean(KEY_LIMPEZA_PENDENTE, false)
            .putString(KEY_IDS_PENDENTES_LIMPEZA, "")
            .commit()
        if (!ok) {
            estadoAutorizacaoIncerto = true
            return false
        }
        estadoAutorizacaoIncerto = false
        return true
    }

    fun registrarAgendamento(registro: RegistroAgendamento): Boolean = synchronized(lock) {
        if (registro.id !in 1..MAX_ID_ANDROID) return false
        if (estadoAutorizacaoIncerto) return false
        if (!prefs.getBoolean(KEY_AUTORIZADO, false)) return false
        if (prefs.getBoolean(KEY_LIMPEZA_PENDENTE, false)) return false
        if (registro.escopoConta != (prefs.getString(KEY_ESCOPO_ATIVO, "") ?: "")) return false
        if (registro.geracaoSessao != prefs.getLong(KEY_GERACAO_SESSAO, 0L)) return false

        val emissoes = lerEmissoesJsonSeguro() ?: return false
        val chaveEmissao = chaveEmissao(registro.escopoConta, registro.lembreteId, registro.estagio)
        if (emissoes.optLong(chaveEmissao, 0L) > 0L) return false

        val agendamentos = lerAgendamentosJsonSeguro() ?: return false
        agendamentos.put(registro.id.toString(), paraJson(registro))
        return prefs.edit()
            .putString(KEY_AGENDAMENTOS, agendamentos.toString())
            .commit()
    }

    fun podeEntregar(
        id: Int,
        escopoConta: String,
        geracaoSessaoRecebida: Long,
        lembreteId: String,
        estagio: String,
    ): Boolean = synchronized(lock) {
        if (id !in 1..MAX_ID_ANDROID) return false
        if (estadoAutorizacaoIncerto) return false
        if (!prefs.getBoolean(KEY_AUTORIZADO, false)) return false
        if (prefs.getBoolean(KEY_LIMPEZA_PENDENTE, false)) return false
        if (escopoConta != (prefs.getString(KEY_ESCOPO_ATIVO, "") ?: "")) return false
        if (geracaoSessaoRecebida != prefs.getLong(KEY_GERACAO_SESSAO, 0L)) return false

        val emissoes = lerEmissoesJsonSeguro() ?: return false
        if (emissoes.optLong(chaveEmissao(escopoConta, lembreteId, estagio), 0L) > 0L) {
            return false
        }

        val agendamentos = lerAgendamentosJsonSeguro() ?: return false
        val obj = agendamentos.optJSONObject(id.toString()) ?: return false
        if (obj.optString("escopoConta") != escopoConta) return false
        if (obj.optLong("geracaoSessao") != geracaoSessaoRecebida) return false
        if (obj.optString("lembreteId") != lembreteId) return false
        if (obj.optString("estagio") != estagio) return false
        if (obj.optLong("entregueEmUtcMs", 0L) > 0L) return false
        return true
    }

    /**
     * Classifica qual limpeza segura deve ser feita quando um alarme recebido
     * foi recusado por [podeEntregar], garantindo que:
     * - alarmes antigos nunca cancelem ou removam agendamentos válidos de outra
     *   sessão/geração/lembrete que reutilizaram o mesmo `id`;
     * - registros de publicação já confirmados (`entregueEmUtcMs > 0L`) sejam
     *   preservados até a sincronização com o Dart.
     */
    fun classificarAlarmeBloqueado(
        id: Int,
        escopoConta: String,
        geracaoSessaoRecebida: Long,
        lembreteId: String,
        estagio: String,
    ): AcaoAlarmeBloqueado = synchronized(lock) {
        if (id !in 1..MAX_ID_ANDROID) return AcaoAlarmeBloqueado.IGNORAR
        val agendamentos = lerAgendamentosJsonSeguro() ?: return AcaoAlarmeBloqueado.IGNORAR
        val obj = agendamentos.optJSONObject(id.toString())
            ?: return AcaoAlarmeBloqueado.APENAS_CANCELAR_ALARME

        val mesmoRegistro = obj.optString("escopoConta") == escopoConta &&
            obj.optLong("geracaoSessao") == geracaoSessaoRecebida &&
            obj.optString("lembreteId") == lembreteId &&
            obj.optString("estagio") == estagio

        if (!mesmoRegistro) {
            // O ID agora pertence a outra geração/sessão/lembrete.
            return AcaoAlarmeBloqueado.IGNORAR
        }
        if (obj.optLong("entregueEmUtcMs", 0L) > 0L) {
            // Publicação já registrada aguardando sincronização com o Dart.
            return AcaoAlarmeBloqueado.APENAS_CANCELAR_ALARME
        }
        return AcaoAlarmeBloqueado.CANCELAR_E_REMOVER
    }

    enum class DiagnosticoExibicao { OK, SESSAO_INVALIDA, JA_REGISTRADA, FALHA }

    fun podeExibirImediatamente(
        id: Int,
        escopoConta: String,
        geracaoSessaoRecebida: Long,
        lembreteId: String,
        estagio: String,
    ): Boolean = diagnosticarExibicao(
        id,
        escopoConta,
        geracaoSessaoRecebida,
        lembreteId,
        estagio,
    ) == DiagnosticoExibicao.OK

    /** Mesmas regras de [podeExibirImediatamente], distinguindo o motivo da recusa. */
    fun diagnosticarExibicao(
        id: Int,
        escopoConta: String,
        geracaoSessaoRecebida: Long,
        lembreteId: String,
        estagio: String,
    ): DiagnosticoExibicao = synchronized(lock) {
        if (id !in 1..MAX_ID_ANDROID) return DiagnosticoExibicao.FALHA
        if (estadoAutorizacaoIncerto) return DiagnosticoExibicao.SESSAO_INVALIDA
        if (!prefs.getBoolean(KEY_AUTORIZADO, false)) return DiagnosticoExibicao.SESSAO_INVALIDA
        if (prefs.getBoolean(KEY_LIMPEZA_PENDENTE, false)) return DiagnosticoExibicao.SESSAO_INVALIDA
        if (escopoConta != (prefs.getString(KEY_ESCOPO_ATIVO, "") ?: "")) {
            return DiagnosticoExibicao.SESSAO_INVALIDA
        }
        if (geracaoSessaoRecebida != prefs.getLong(KEY_GERACAO_SESSAO, 0L)) {
            return DiagnosticoExibicao.SESSAO_INVALIDA
        }
        val emissoes = lerEmissoesJsonSeguro() ?: return DiagnosticoExibicao.FALHA
        return if (emissoes.optLong(chaveEmissao(escopoConta, lembreteId, estagio), 0L) <= 0L) {
            DiagnosticoExibicao.OK
        } else {
            DiagnosticoExibicao.JA_REGISTRADA
        }
    }

    /**
     * Registra a publicação aceita pelo Android (`NotificationManager.notify`)
     * somente se a sessão e geração continuarem autorizadas.
     */
    fun registrarEntrega(
        id: Int,
        escopoConta: String,
        geracaoSessaoAtual: Long,
        lembreteId: String,
        criterio: String,
        estagio: String,
        entregueEmUtcMs: Long,
    ): Boolean = synchronized(lock) {
        if (estadoAutorizacaoIncerto) return false
        if (!prefs.getBoolean(KEY_AUTORIZADO, false)) return false
        if (prefs.getBoolean(KEY_LIMPEZA_PENDENTE, false)) return false
        if (escopoConta != (prefs.getString(KEY_ESCOPO_ATIVO, "") ?: "")) return false
        if (geracaoSessaoAtual != prefs.getLong(KEY_GERACAO_SESSAO, 0L)) return false

        val emissoes = lerEmissoesJsonSeguro() ?: return false
        emissoes.put(chaveEmissao(escopoConta, lembreteId, estagio), entregueEmUtcMs)

        val agendamentos = lerAgendamentosJsonSeguro() ?: return false
        val existente = agendamentos.optJSONObject(id.toString())
        if (existente != null &&
            existente.optString("escopoConta") == escopoConta &&
            existente.optLong("geracaoSessao") == geracaoSessaoAtual &&
            existente.optString("lembreteId") == lembreteId &&
            existente.optString("estagio") == estagio
        ) {
            existente.put("entregueEmUtcMs", entregueEmUtcMs)
            agendamentos.put(id.toString(), existente)
        } else {
            agendamentos.put(
                id.toString(),
                paraJson(
                    RegistroAgendamento(
                        id = id,
                        escopoConta = escopoConta,
                        geracaoSessao = geracaoSessaoAtual,
                        lembreteId = lembreteId,
                        criterio = criterio,
                        estagio = estagio,
                        dispararEmUtcMs = 0L,
                        fusoIana = "",
                        dataAno = 0,
                        dataMes = 0,
                        dataDia = 0,
                        horaMinutos = 0,
                        entregueEmUtcMs = entregueEmUtcMs,
                    ),
                ),
            )
        }
        return prefs.edit()
            .putString(KEY_AGENDAMENTOS, agendamentos.toString())
            .putString(KEY_EMISSOES, emissoes.toString())
            .commit()
    }

    fun removerAgendamento(id: Int): Boolean = synchronized(lock) {
        val agendamentos = lerAgendamentosJsonSeguro() ?: return false
        if (!agendamentos.has(id.toString())) return true
        agendamentos.remove(id.toString())
        return prefs.edit()
            .putString(KEY_AGENDAMENTOS, agendamentos.toString())
            .commit()
    }

    fun limparEmissao(
        escopoConta: String,
        lembreteId: String,
        estagio: String?,
    ): Boolean = synchronized(lock) {
        val emissoes = lerEmissoesJsonSeguro() ?: return false
        var alterou = false
        if (estagio != null) {
            val chave = chaveEmissao(escopoConta, lembreteId, estagio)
            if (emissoes.has(chave)) {
                emissoes.remove(chave)
                alterou = true
            }
        } else {
            val prefixo = "$escopoConta$SEP$lembreteId$SEP"
            val remover = mutableListOf<String>()
            val keys = emissoes.keys()
            while (keys.hasNext()) {
                val k = keys.next()
                if (k.startsWith(prefixo)) remover.add(k)
            }
            for (k in remover) {
                emissoes.remove(k)
                alterou = true
            }
        }
        if (!alterou) return true
        return prefs.edit().putString(KEY_EMISSOES, emissoes.toString()).commit()
    }

    fun listarAgendamentos(): List<RegistroAgendamento> = synchronized(lock) {
        val agendamentos = lerAgendamentosJsonSeguro() ?: return emptyList()
        val lista = mutableListOf<RegistroAgendamento>()
        val keys = agendamentos.keys()
        while (keys.hasNext()) {
            val obj = agendamentos.optJSONObject(keys.next()) ?: continue
            val reg = deJson(obj) ?: continue
            lista.add(reg)
        }
        return lista
    }

    fun atualizarDisparoAgendamento(
        id: Int,
        novoDispararEmUtcMs: Long,
        novoFusoIana: String,
    ): Boolean = synchronized(lock) {
        val agendamentos = lerAgendamentosJsonSeguro() ?: return false
        val obj = agendamentos.optJSONObject(id.toString()) ?: return false
        obj.put("dispararEmUtcMs", novoDispararEmUtcMs)
        obj.put("fusoIana", novoFusoIana)
        agendamentos.put(id.toString(), obj)
        return prefs.edit().putString(KEY_AGENDAMENTOS, agendamentos.toString()).commit()
    }

    fun obterEstadoParaDart(): Map<String, Any?> = synchronized(lock) {
        val registros = listarAgendamentos()
        val entregas = registros
            .filter { it.entregueEmUtcMs > 0L }
            .map {
                mapOf(
                    "id" to it.id,
                    "escopoConta" to it.escopoConta,
                    "lembreteId" to it.lembreteId,
                    "criterio" to it.criterio,
                    "estagio" to it.estagio,
                    "entregueEmUtcMs" to it.entregueEmUtcMs,
                )
            }
        val pendentes = registros
            .filter { it.entregueEmUtcMs <= 0L && it.criterio == "data" }
            .map { it.id }
        return mapOf(
            "escopoAtivo" to escopoAtivo,
            "geracaoSessao" to geracaoSessao,
            "autorizado" to autorizado,
            "limpezaPendente" to limpezaPendente,
            "agendadosPendentesIds" to pendentes,
            "entregasConfirmadas" to entregas,
        )
    }

    private fun lerAgendamentosJsonSeguro(): JSONObject? {
        val bruto = prefs.getString(KEY_AGENDAMENTOS, null) ?: return JSONObject()
        return try {
            JSONObject(bruto)
        } catch (_: Exception) {
            null
        }
    }

    private fun lerEmissoesJsonSeguro(): JSONObject? {
        val bruto = prefs.getString(KEY_EMISSOES, null) ?: return JSONObject()
        return try {
            JSONObject(bruto)
        } catch (_: Exception) {
            null
        }
    }

    private fun chaveEmissao(escopoConta: String, lembreteId: String, estagio: String): String =
        "$escopoConta$SEP$lembreteId$SEP$estagio"

    private fun paraJson(r: RegistroAgendamento): JSONObject = JSONObject().apply {
        put("id", r.id)
        put("escopoConta", r.escopoConta)
        put("geracaoSessao", r.geracaoSessao)
        put("lembreteId", r.lembreteId)
        put("criterio", r.criterio)
        put("estagio", r.estagio)
        put("dispararEmUtcMs", r.dispararEmUtcMs)
        put("fusoIana", r.fusoIana)
        put("dataAno", r.dataAno)
        put("dataMes", r.dataMes)
        put("dataDia", r.dataDia)
        put("horaMinutos", r.horaMinutos)
        put("entregueEmUtcMs", r.entregueEmUtcMs)
    }

    private fun deJson(obj: JSONObject): RegistroAgendamento? {
        val id = obj.optInt("id", -1)
        if (id !in 1..MAX_ID_ANDROID) return null
        return RegistroAgendamento(
            id = id,
            escopoConta = obj.optString("escopoConta", ""),
            geracaoSessao = obj.optLong("geracaoSessao", 0L),
            lembreteId = obj.optString("lembreteId", ""),
            criterio = obj.optString("criterio", "data"),
            estagio = obj.optString("estagio", ""),
            dispararEmUtcMs = obj.optLong("dispararEmUtcMs", 0L),
            fusoIana = obj.optString("fusoIana", ""),
            dataAno = obj.optInt("dataAno", 0),
            dataMes = obj.optInt("dataMes", 0),
            dataDia = obj.optInt("dataDia", 0),
            horaMinutos = obj.optInt("horaMinutos", 0),
            entregueEmUtcMs = obj.optLong("entregueEmUtcMs", 0L),
        )
    }

    companion object {
        const val MAX_ID_ANDROID = Int.MAX_VALUE
        internal val lock = Any()

        @Volatile
        internal var estadoAutorizacaoIncerto: Boolean = false

        @Volatile
        private var ultimaGeracaoConhecida: Long = 0L

        internal fun resetarEstadoMemoriaParaTeste() = synchronized(lock) {
            estadoAutorizacaoIncerto = false
            ultimaGeracaoConhecida = 0L
        }

        private const val PREFS_NAME = "meusveiculos_notif_auth"
        private const val KEY_ESCOPO_ATIVO = "escopo_ativo"
        private const val KEY_GERACAO_SESSAO = "geracao_sessao"
        private const val KEY_AUTORIZADO = "autorizado"
        private const val KEY_LIMPEZA_PENDENTE = "limpeza_pendente"
        private const val KEY_AGENDAMENTOS = "agendamentos_json"
        private const val KEY_EMISSOES = "emissoes_json"
        private const val KEY_IDS_PENDENTES_LIMPEZA = "ids_pendentes_limpeza"
        private const val SEP = "\u001e"
    }
}
