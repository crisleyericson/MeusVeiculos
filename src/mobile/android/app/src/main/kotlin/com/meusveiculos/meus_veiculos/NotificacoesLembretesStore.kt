package com.meusveiculos.meus_veiculos

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONObject

/**
 * Estado persistente de autorização de entrega e controle de notificações na
 * camada Android (SharedPreferences privado, sem dados pessoais ou detalhes
 * sensíveis do lembrete/veículo).
 *
 * A autorização é verificada atomicamente antes de qualquer agendamento,
 * exibição imediata, disparo de BroadcastReceiver ou reagendamento no boot.
 */
class NotificacoesLembretesStore(context: Context) {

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
    )

    private val prefs: SharedPreferences =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    val escopoAtivo: String
        get() = prefs.getString(KEY_ESCOPO_ATIVO, "") ?: ""

    val geracaoSessao: Long
        get() = prefs.getLong(KEY_GERACAO_SESSAO, 0L)

    val autorizado: Boolean
        get() = prefs.getBoolean(KEY_AUTORIZADO, false)

    val limpezaPendente: Boolean
        get() = prefs.getBoolean(KEY_LIMPEZA_PENDENTE, false)

    /**
     * Ativa a autorização de entrega para [escopoConta].
     * Se o escopo mudou ou não havia sessão autorizada, avança a geração de
     * sessão atomicamente com commit() síncrono.
     */
    @Synchronized
    fun ativarSessao(escopoConta: String): Long {
        val escopoAtual = escopoAtivo
        val autorizadoAtual = autorizado
        val geracaoAtual = geracaoSessao
        if (autorizadoAtual && escopoAtual == escopoConta && geracaoAtual > 0L) {
            return geracaoAtual
        }
        val novaGeracao = geracaoAtual + 1L
        val agendamentos = lerAgendamentosJson()
        val idsParaManter = JSONObject()
        val keys = agendamentos.keys()
        while (keys.hasNext()) {
            val k = keys.next()
            val obj = agendamentos.optJSONObject(k) ?: continue
            // Descarta agendamentos de sessões anteriores ou outro escopo.
            if (obj.optString("escopoConta") == escopoConta &&
                obj.optLong("geracaoSessao") == novaGeracao
            ) {
                idsParaManter.put(k, obj)
            }
        }
        prefs.edit()
            .putString(KEY_ESCOPO_ATIVO, escopoConta)
            .putLong(KEY_GERACAO_SESSAO, novaGeracao)
            .putBoolean(KEY_AUTORIZADO, true)
            .putString(KEY_AGENDAMENTOS, idsParaManter.toString())
            .commit()
        return novaGeracao
    }

    /**
     * Invalida a sessão atual ANTES de qualquer tentativa de cancelamento no
     * AlarmManager/NotificationManager, persistindo `limpezaPendente = true`
     * e incrementando `geracaoSessao` com commit() síncrono.
     *
     * Mesmo se o cancelamento externo falhar ou o processo for encerrado
     * abruptamente, nenhum alarme atrasado ou BOOT_COMPLETED conseguirá exibir
     * notificações da sessão encerrada.
     */
    @Synchronized
    fun invalidarSessao(escopoAnterior: String?, proximoEscopo: String?): ResultadoInvalidacao {
        val novaGeracao = geracaoSessao + 1L
        val agendamentos = lerAgendamentosJson()
        val idsParaCancelar = mutableListOf<Int>()
        val keys = agendamentos.keys()
        while (keys.hasNext()) {
            val k = keys.next()
            val obj = agendamentos.optJSONObject(k) ?: continue
            val id = obj.optInt("id", -1)
            if (id in 1..MAX_ID_ANDROID) {
                idsParaCancelar.add(id)
            }
        }
        // Remove emissões da conta encerrada (ou todas se escopoAnterior == null).
        val emissoes = lerEmissoesJson()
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

        val temProximo = proximoEscopo != null
        prefs.edit()
            .putLong(KEY_GERACAO_SESSAO, novaGeracao)
            .putBoolean(KEY_AUTORIZADO, temProximo)
            .putString(KEY_ESCOPO_ATIVO, proximoEscopo ?: "")
            .putBoolean(KEY_LIMPEZA_PENDENTE, true)
            .putString(KEY_AGENDAMENTOS, JSONObject().toString())
            .putString(KEY_EMISSOES, emissoesRestantes.toString())
            .putString(KEY_IDS_PENDENTES_LIMPEZA, idsParaCancelar.joinToString(","))
            .commit()

        return ResultadoInvalidacao(novaGeracao, idsParaCancelar)
    }

    @Synchronized
    fun obterIdsPendentesLimpeza(): List<Int> {
        val bruto = prefs.getString(KEY_IDS_PENDENTES_LIMPEZA, "") ?: ""
        if (bruto.isBlank()) return emptyList()
        return bruto.split(",")
            .mapNotNull { it.trim().toIntOrNull() }
            .filter { it in 1..MAX_ID_ANDROID }
    }

    @Synchronized
    fun marcarLimpezaConcluida() {
        prefs.edit()
            .putBoolean(KEY_LIMPEZA_PENDENTE, false)
            .putString(KEY_IDS_PENDENTES_LIMPEZA, "")
            .commit()
    }

    @Synchronized
    fun registrarAgendamento(registro: RegistroAgendamento): Boolean {
        if (registro.id !in 1..MAX_ID_ANDROID) return false
        if (!autorizado) return false
        if (registro.escopoConta != escopoAtivo) return false
        if (registro.geracaoSessao != geracaoSessao) return false

        // Não agenda se já houve emissão confirmada para (escopo, lembrete, estagio).
        val chaveEmissao = chaveEmissao(registro.escopoConta, registro.lembreteId, registro.estagio)
        val emissoes = lerEmissoesJson()
        if (emissoes.optLong(chaveEmissao, 0L) > 0L) return false

        val agendamentos = lerAgendamentosJson()
        agendamentos.put(registro.id.toString(), paraJson(registro))
        return prefs.edit()
            .putString(KEY_AGENDAMENTOS, agendamentos.toString())
            .commit()
    }

    @Synchronized
    fun podeEntregar(
        id: Int,
        escopoConta: String,
        geracaoSessaoRecebida: Long,
        lembreteId: String,
        estagio: String,
    ): Boolean {
        if (id !in 1..MAX_ID_ANDROID) return false
        if (!autorizado || limpezaPendente) return false
        if (escopoConta != escopoAtivo) return false
        if (geracaoSessaoRecebida != geracaoSessao) return false

        val emissoes = lerEmissoesJson()
        if (emissoes.optLong(chaveEmissao(escopoConta, lembreteId, estagio), 0L) > 0L) {
            return false
        }

        val agendamentos = lerAgendamentosJson()
        val obj = agendamentos.optJSONObject(id.toString()) ?: return false
        if (obj.optString("escopoConta") != escopoConta) return false
        if (obj.optLong("geracaoSessao") != geracaoSessaoRecebida) return false
        if (obj.optString("lembreteId") != lembreteId) return false
        if (obj.optString("estagio") != estagio) return false
        if (obj.optLong("entregueEmUtcMs", 0L) > 0L) return false
        return true
    }

    @Synchronized
    fun podeExibirImediatamente(
        id: Int,
        escopoConta: String,
        geracaoSessaoRecebida: Long,
        lembreteId: String,
        estagio: String,
    ): Boolean {
        if (id !in 1..MAX_ID_ANDROID) return false
        if (!autorizado || limpezaPendente) return false
        if (escopoConta != escopoAtivo) return false
        if (geracaoSessaoRecebida != geracaoSessao) return false
        val emissoes = lerEmissoesJson()
        return emissoes.optLong(chaveEmissao(escopoConta, lembreteId, estagio), 0L) <= 0L
    }

    @Synchronized
    fun registrarEntrega(
        id: Int,
        escopoConta: String,
        geracaoSessaoAtual: Long,
        lembreteId: String,
        criterio: String,
        estagio: String,
        entregueEmUtcMs: Long,
    ) {
        val emissoes = lerEmissoesJson()
        emissoes.put(chaveEmissao(escopoConta, lembreteId, estagio), entregueEmUtcMs)

        val agendamentos = lerAgendamentosJson()
        val existente = agendamentos.optJSONObject(id.toString())
        if (existente != null) {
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
                    )
                )
            )
        }
        prefs.edit()
            .putString(KEY_AGENDAMENTOS, agendamentos.toString())
            .putString(KEY_EMISSOES, emissoes.toString())
            .commit()
    }

    @Synchronized
    fun removerAgendamento(id: Int) {
        val agendamentos = lerAgendamentosJson()
        if (agendamentos.has(id.toString())) {
            agendamentos.remove(id.toString())
            prefs.edit()
                .putString(KEY_AGENDAMENTOS, agendamentos.toString())
                .commit()
        }
    }

    @Synchronized
    fun limparEmissao(escopoConta: String, lembreteId: String, estagio: String?) {
        val emissoes = lerEmissoesJson()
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
        if (alterou) {
            prefs.edit().putString(KEY_EMISSOES, emissoes.toString()).commit()
        }
    }

    @Synchronized
    fun listarAgendamentos(): List<RegistroAgendamento> {
        val agendamentos = lerAgendamentosJson()
        val lista = mutableListOf<RegistroAgendamento>()
        val keys = agendamentos.keys()
        while (keys.hasNext()) {
            val obj = agendamentos.optJSONObject(keys.next()) ?: continue
            val reg = deJson(obj) ?: continue
            lista.add(reg)
        }
        return lista
    }

    @Synchronized
    fun atualizarDisparoAgendamento(id: Int, novoDispararEmUtcMs: Long, novoFusoIana: String) {
        val agendamentos = lerAgendamentosJson()
        val obj = agendamentos.optJSONObject(id.toString()) ?: return
        obj.put("dispararEmUtcMs", novoDispararEmUtcMs)
        obj.put("fusoIana", novoFusoIana)
        agendamentos.put(id.toString(), obj)
        prefs.edit().putString(KEY_AGENDAMENTOS, agendamentos.toString()).commit()
    }

    @Synchronized
    fun obterEstadoParaDart(): Map<String, Any?> {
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

    private fun lerAgendamentosJson(): JSONObject {
        val bruto = prefs.getString(KEY_AGENDAMENTOS, null) ?: return JSONObject()
        return try {
            JSONObject(bruto)
        } catch (_: Exception) {
            JSONObject()
        }
    }

    private fun lerEmissoesJson(): JSONObject {
        val bruto = prefs.getString(KEY_EMISSOES, null) ?: return JSONObject()
        return try {
            JSONObject(bruto)
        } catch (_: Exception) {
            JSONObject()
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
