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
        /** Revisão persistente dos critérios do lembrete (0 = desconhecida/obsoleta). */
        val revisao: Long = 0L,
        /** Alarme disparou durante uma transição de revisão: retido para recuperação. */
        val retido: Boolean = false,
        val tentativas: Int = 0,
        val esgotado: Boolean = false,
    )

    /** Intenção durável de publicar (write-ahead), resolvida após confirmação ou recuperação. */
    data class Intencao(
        val id: Int,
        val escopoConta: String,
        val geracaoSessao: Long,
        val lembreteId: String,
        val criterio: String,
        val estagio: String,
        val revisao: Long,
        val tentativaEmUtcMs: Long,
    )

    data class AutorizacaoLembrete(val revisao: Long, val pendente: Long)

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

        /** Disparado durante transição de revisão: reter de forma durável, sem cancelar nem consumir. */
        RETER,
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
            .putString(KEY_AUTORIZACOES, JSONObject().toString())
            .putString(KEY_INTENCOES, JSONObject().toString())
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

        val intencoesAtuais = lerIntencoesJsonSeguro() ?: JSONObject()
        val iKeys = intencoesAtuais.keys()
        while (iKeys.hasNext()) {
            val id = intencoesAtuais.optJSONObject(iKeys.next())?.optInt("id", -1) ?: -1
            if (id in 1..MAX_ID_ANDROID) idsParaCancelar.add(id)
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
            .putString(KEY_AUTORIZACOES, JSONObject().toString())
            .putString(KEY_INTENCOES, JSONObject().toString())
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

    /**
     * Acrescenta [ids] às referências pendentes de limpeza e mantém
     * `limpezaPendente = true`. Retorna `false` se NÃO foi possível persistir:
     * a operação chamadora deve então falhar preservando as referências.
     */
    fun adicionarIdsPendentesLimpeza(ids: List<Int>): Boolean = synchronized(lock) {
        val uniao = (obterIdsPendentesLimpezaInterno() + ids)
            .filter { it in 1..MAX_ID_ANDROID }
            .distinct()
        val ok = prefs.edit()
            .putBoolean(KEY_LIMPEZA_PENDENTE, true)
            .putString(KEY_IDS_PENDENTES_LIMPEZA, uniao.joinToString(","))
            .commit()
        if (!ok) estadoAutorizacaoIncerto = true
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
        if (!revisaoVigenteInterno(registro.escopoConta, registro.lembreteId, registro.revisao)) {
            return false
        }

        val emissoes = lerEmissoesJsonSeguro() ?: return false
        val chaveEmissao = chaveEmissao(
            registro.escopoConta,
            registro.lembreteId,
            registro.estagio,
            registro.revisao,
        )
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
        revisao: Long,
    ): Boolean = synchronized(lock) {
        if (id !in 1..MAX_ID_ANDROID) return false
        if (estadoAutorizacaoIncerto) return false
        if (bloqueioRestauracaoAtivo(escopoConta)) return false
        if (!prefs.getBoolean(KEY_AUTORIZADO, false)) return false
        if (prefs.getBoolean(KEY_LIMPEZA_PENDENTE, false)) return false
        if (escopoConta != (prefs.getString(KEY_ESCOPO_ATIVO, "") ?: "")) return false
        if (geracaoSessaoRecebida != prefs.getLong(KEY_GERACAO_SESSAO, 0L)) return false
        if (!revisaoVigenteInterno(escopoConta, lembreteId, revisao)) return false

        val emissoes = lerEmissoesJsonSeguro() ?: return false
        if (emissoes.optLong(chaveEmissao(escopoConta, lembreteId, estagio, revisao), 0L) > 0L) {
            return false
        }

        val agendamentos = lerAgendamentosJsonSeguro() ?: return false
        val obj = agendamentos.optJSONObject(id.toString()) ?: return false
        if (obj.optString("escopoConta") != escopoConta) return false
        if (obj.optLong("geracaoSessao") != geracaoSessaoRecebida) return false
        if (obj.optString("lembreteId") != lembreteId) return false
        if (obj.optString("estagio") != estagio) return false
        if (obj.optLong("revisao", 0L) != revisao) return false
        if (obj.optLong("entregueEmUtcMs", 0L) > 0L) return false
        return true
    }

    /**
     * Classifica qual limpeza segura deve ser feita quando um alarme recebido
     * foi recusado por [podeEntregar], garantindo que:
     * - alarmes antigos nunca cancelem ou removam agendamentos válidos de outra
     *   sessão/geração/lembrete/revisão que reutilizaram o mesmo `id`;
     * - registros de publicação já confirmados (`entregueEmUtcMs > 0L`) sejam
     *   preservados até a sincronização com o Dart;
     * - alarme disparado DURANTE uma transição de revisão (lembrete em edição)
     *   seja RETIDO de forma durável (nunca cancelado nem consumido) até que a
     *   revisão seja resolvida pelo Dart.
     */
    fun classificarAlarmeBloqueado(
        id: Int,
        escopoConta: String,
        geracaoSessaoRecebida: Long,
        lembreteId: String,
        estagio: String,
        revisao: Long,
    ): AcaoAlarmeBloqueado = synchronized(lock) {
        if (id !in 1..MAX_ID_ANDROID) return AcaoAlarmeBloqueado.IGNORAR
        val agendamentos = lerAgendamentosJsonSeguro() ?: return AcaoAlarmeBloqueado.IGNORAR
        val obj = agendamentos.optJSONObject(id.toString())
            ?: return AcaoAlarmeBloqueado.APENAS_CANCELAR_ALARME

        val mesmoRegistro = obj.optString("escopoConta") == escopoConta &&
            obj.optLong("geracaoSessao") == geracaoSessaoRecebida &&
            obj.optString("lembreteId") == lembreteId &&
            obj.optString("estagio") == estagio &&
            obj.optLong("revisao", 0L) == revisao

        if (!mesmoRegistro) {
            // O ID agora pertence a outra geração/sessão/lembrete/revisão.
            return AcaoAlarmeBloqueado.IGNORAR
        }
        if (obj.optLong("entregueEmUtcMs", 0L) > 0L) {
            // Publicação já registrada aguardando sincronização com o Dart.
            return AcaoAlarmeBloqueado.APENAS_CANCELAR_ALARME
        }
        val sessaoOk = !estadoAutorizacaoIncerto &&
            prefs.getBoolean(KEY_AUTORIZADO, false) &&
            !prefs.getBoolean(KEY_LIMPEZA_PENDENTE, false) &&
            escopoConta == (prefs.getString(KEY_ESCOPO_ATIVO, "") ?: "") &&
            geracaoSessaoRecebida == prefs.getLong(KEY_GERACAO_SESSAO, 0L)
        if (sessaoOk && emTransicaoInterno(escopoConta, lembreteId)) {
            return AcaoAlarmeBloqueado.RETER
        }
        return AcaoAlarmeBloqueado.CANCELAR_E_REMOVER
    }

    enum class DiagnosticoExibicao {
        OK,
        SESSAO_INVALIDA,
        REVISAO_OBSOLETA,
        JA_REGISTRADA,
        FALHA,

        /** Restauração de backup pendente para o escopo: nenhuma publicação. */
        RESTAURACAO_PENDENTE,
    }

    fun podeExibirImediatamente(
        id: Int,
        escopoConta: String,
        geracaoSessaoRecebida: Long,
        lembreteId: String,
        estagio: String,
        revisao: Long,
    ): Boolean = diagnosticarExibicao(
        id,
        escopoConta,
        geracaoSessaoRecebida,
        lembreteId,
        estagio,
        revisao,
    ) == DiagnosticoExibicao.OK

    /** Mesmas regras de [podeExibirImediatamente], distinguindo o motivo da recusa. */
    fun diagnosticarExibicao(
        id: Int,
        escopoConta: String,
        geracaoSessaoRecebida: Long,
        lembreteId: String,
        estagio: String,
        revisao: Long,
    ): DiagnosticoExibicao = synchronized(lock) {
        if (id !in 1..MAX_ID_ANDROID) return DiagnosticoExibicao.FALHA
        if (estadoAutorizacaoIncerto) return DiagnosticoExibicao.SESSAO_INVALIDA
        if (!prefs.getBoolean(KEY_AUTORIZADO, false)) return DiagnosticoExibicao.SESSAO_INVALIDA
        if (bloqueioRestauracaoAtivo(escopoConta)) return DiagnosticoExibicao.RESTAURACAO_PENDENTE
        if (prefs.getBoolean(KEY_LIMPEZA_PENDENTE, false)) return DiagnosticoExibicao.SESSAO_INVALIDA
        if (escopoConta != (prefs.getString(KEY_ESCOPO_ATIVO, "") ?: "")) {
            return DiagnosticoExibicao.SESSAO_INVALIDA
        }
        if (geracaoSessaoRecebida != prefs.getLong(KEY_GERACAO_SESSAO, 0L)) {
            return DiagnosticoExibicao.SESSAO_INVALIDA
        }
        if (!revisaoVigenteInterno(escopoConta, lembreteId, revisao)) {
            return DiagnosticoExibicao.REVISAO_OBSOLETA
        }
        val emissoes = lerEmissoesJsonSeguro() ?: return DiagnosticoExibicao.FALHA
        return if (
            emissoes.optLong(chaveEmissao(escopoConta, lembreteId, estagio, revisao), 0L) <= 0L
        ) {
            DiagnosticoExibicao.OK
        } else {
            DiagnosticoExibicao.JA_REGISTRADA
        }
    }

    /**
     * Registra a intenção DURÁVEL de publicar (write-ahead) ANTES de chamar
     * `NotificationManager.notify`. Só grava se sessão, geração e revisão
     * continuarem autorizadas e a emissão do estágio/revisão ainda não existir.
     * Mantém o instante da primeira tentativa se a intenção já existir.
     */
    fun registrarIntencao(intencao: Intencao): Boolean = synchronized(lock) {
        if (diagnosticarExibicao(
                intencao.id,
                intencao.escopoConta,
                intencao.geracaoSessao,
                intencao.lembreteId,
                intencao.estagio,
                intencao.revisao,
            ) != DiagnosticoExibicao.OK
        ) {
            return false
        }
        val intencoes = lerIntencoesJsonSeguro() ?: return false
        val existente = intencoes.optJSONObject(intencao.id.toString())
        val aGravar = if (existente != null &&
            existente.optString("lembreteId") == intencao.lembreteId &&
            existente.optString("estagio") == intencao.estagio &&
            existente.optLong("revisao", 0L) == intencao.revisao &&
            existente.optLong("tentativaEmUtcMs", 0L) > 0L
        ) {
            intencao.copy(tentativaEmUtcMs = existente.optLong("tentativaEmUtcMs"))
        } else {
            intencao
        }
        intencoes.put(intencao.id.toString(), intencaoParaJson(aGravar))
        return prefs.edit().putString(KEY_INTENCOES, intencoes.toString()).commit()
    }

    fun obterIntencao(id: Int): Intencao? = synchronized(lock) {
        val intencoes = lerIntencoesJsonSeguro() ?: return null
        val obj = intencoes.optJSONObject(id.toString()) ?: return null
        return intencaoDeJson(obj)
    }

    fun listarIntencoes(): List<Intencao> = synchronized(lock) {
        val intencoes = lerIntencoesJsonSeguro() ?: return emptyList()
        val lista = mutableListOf<Intencao>()
        val keys = intencoes.keys()
        while (keys.hasNext()) {
            val obj = intencoes.optJSONObject(keys.next()) ?: continue
            intencaoDeJson(obj)?.let { lista.add(it) }
        }
        return lista
    }

    fun removerIntencao(id: Int): Boolean = synchronized(lock) {
        val intencoes = lerIntencoesJsonSeguro() ?: return false
        if (!intencoes.has(id.toString())) return true
        intencoes.remove(id.toString())
        return prefs.edit().putString(KEY_INTENCOES, intencoes.toString()).commit()
    }

    /**
     * Confirma DURAVELMENTE a publicação aceita pelo Android
     * (`NotificationManager.notify`) somente se sessão, geração e revisão
     * continuarem autorizadas. Grava entrega, emissão (por estágio e revisão) e
     * remove a intenção em UM único `commit()`. Retorna `false` se o commit
     * falhar: o chamador NUNCA deve interpretar isso como sucesso durável.
     */
    fun registrarEntrega(
        id: Int,
        escopoConta: String,
        geracaoSessaoAtual: Long,
        lembreteId: String,
        criterio: String,
        estagio: String,
        entregueEmUtcMs: Long,
        revisao: Long,
    ): Boolean = synchronized(lock) {
        if (estadoAutorizacaoIncerto) return false
        if (!prefs.getBoolean(KEY_AUTORIZADO, false)) return false
        if (prefs.getBoolean(KEY_LIMPEZA_PENDENTE, false)) return false
        if (escopoConta != (prefs.getString(KEY_ESCOPO_ATIVO, "") ?: "")) return false
        if (geracaoSessaoAtual != prefs.getLong(KEY_GERACAO_SESSAO, 0L)) return false
        if (!revisaoVigenteInterno(escopoConta, lembreteId, revisao)) return false

        val emissoes = lerEmissoesJsonSeguro() ?: return false
        emissoes.put(chaveEmissao(escopoConta, lembreteId, estagio, revisao), entregueEmUtcMs)

        val agendamentos = lerAgendamentosJsonSeguro() ?: return false
        val intencoes = lerIntencoesJsonSeguro() ?: return false
        val existente = agendamentos.optJSONObject(id.toString())
        if (existente != null &&
            existente.optString("escopoConta") == escopoConta &&
            existente.optLong("geracaoSessao") == geracaoSessaoAtual &&
            existente.optString("lembreteId") == lembreteId &&
            existente.optString("estagio") == estagio &&
            existente.optLong("revisao", 0L) == revisao
        ) {
            existente.put("entregueEmUtcMs", entregueEmUtcMs)
            existente.put("retido", false)
            existente.put("esgotado", false)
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
                        revisao = revisao,
                    ),
                ),
            )
        }
        intencoes.remove(id.toString())
        return prefs.edit()
            .putString(KEY_AGENDAMENTOS, agendamentos.toString())
            .putString(KEY_EMISSOES, emissoes.toString())
            .putString(KEY_INTENCOES, intencoes.toString())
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

    /**
     * Limpa marcações de emissão. Com [revisao] limpa SOMENTE a emissão dessa
     * revisão (a limpeza de uma revisão anterior nunca elimina a emissão válida
     * da revisão atual); sem [revisao] limpa todas as revisões.
     */
    fun limparEmissao(
        escopoConta: String,
        lembreteId: String,
        estagio: String?,
        revisao: Long? = null,
    ): Boolean = synchronized(lock) {
        val emissoes = lerEmissoesJsonSeguro() ?: return false
        var alterou = false
        val prefixo = "$escopoConta$SEP$lembreteId$SEP"
        val remover = mutableListOf<String>()
        val keys = emissoes.keys()
        while (keys.hasNext()) {
            val k = keys.next()
            if (!k.startsWith(prefixo)) continue
            val partes = k.substring(prefixo.length).split(SEP)
            val estagioDaChave = partes.getOrNull(0) ?: continue
            val revisaoDaChave = partes.getOrNull(1)?.toLongOrNull() ?: 0L
            if (estagio != null && estagioDaChave != estagio) continue
            if (revisao != null && revisaoDaChave != revisao) continue
            remover.add(k)
        }
        for (k in remover) {
            emissoes.remove(k)
            alterou = true
        }
        if (!alterou) return true
        return prefs.edit().putString(KEY_EMISSOES, emissoes.toString()).commit()
    }

    // ---------------------------------------------------------------------
    // Autorização persistente de revisão por lembrete (espelho do Drift).
    // ---------------------------------------------------------------------

    /** Revisão autorizada e revisão em transição (`0` = nenhuma) de um lembrete. */
    fun obterAutorizacao(escopoConta: String, lembreteId: String): AutorizacaoLembrete? =
        synchronized(lock) {
            val obj = lerAutorizacoesJsonSeguro()
                ?.optJSONObject(chaveAutorizacao(escopoConta, lembreteId)) ?: return null
            AutorizacaoLembrete(obj.optLong("rev", 0L), obj.optLong("pend", 0L))
        }

    fun revisaoVigente(escopoConta: String, lembreteId: String, revisao: Long): Boolean =
        synchronized(lock) { revisaoVigenteInterno(escopoConta, lembreteId, revisao) }

    fun emTransicao(escopoConta: String, lembreteId: String): Boolean =
        synchronized(lock) { emTransicaoInterno(escopoConta, lembreteId) }

    /**
     * N1: fecha DURAVELMENTE a autorização do lembrete (nenhuma revisão
     * autorizada) e registra a revisão pendente. Exige sessão ativa do escopo.
     * Retorna `false` se o commit falhar: a edição deve ser abortada.
     */
    fun iniciarTransicao(escopoConta: String, lembreteId: String, revisaoPendente: Long): Boolean =
        synchronized(lock) {
            if (revisaoPendente <= 0L) return false
            if (estadoAutorizacaoIncerto) return false
            if (bloqueioRestauracaoAtivo(escopoConta)) return false
            if (!prefs.getBoolean(KEY_AUTORIZADO, false)) return false
            if (prefs.getBoolean(KEY_LIMPEZA_PENDENTE, false)) return false
            if (escopoConta != (prefs.getString(KEY_ESCOPO_ATIVO, "") ?: "")) return false
            val autorizacoes = lerAutorizacoesJsonSeguro() ?: return false
            autorizacoes.put(
                chaveAutorizacao(escopoConta, lembreteId),
                JSONObject().put("rev", 0L).put("pend", revisaoPendente),
            )
            return prefs.edit().putString(KEY_AUTORIZACOES, autorizacoes.toString()).commit()
        }

    /**
     * Define (N2/rollback/sincronização) a revisão autorizada de um lembrete
     * como [revisao] (> 0) ou revoga a autorização (`revisao <= 0`). Exige
     * sessão ativa do escopo.
     */
    fun definirAutorizacao(escopoConta: String, lembreteId: String, revisao: Long): Boolean =
        synchronized(lock) {
            if (estadoAutorizacaoIncerto) return false
            if (!prefs.getBoolean(KEY_AUTORIZADO, false)) return false
            if (escopoConta != (prefs.getString(KEY_ESCOPO_ATIVO, "") ?: "")) return false
            val autorizacoes = lerAutorizacoesJsonSeguro() ?: return false
            val chave = chaveAutorizacao(escopoConta, lembreteId)
            if (revisao > 0L) {
                autorizacoes.put(chave, JSONObject().put("rev", revisao).put("pend", 0L))
            } else {
                autorizacoes.remove(chave)
            }
            return prefs.edit().putString(KEY_AUTORIZACOES, autorizacoes.toString()).commit()
        }

    /**
     * Substitui, em um único commit, TODAS as autorizações do [escopoConta] pelo
     * mapa [vigentes] (lembreteId → revisão vigente no Drift). O Drift é a fonte
     * de verdade: transições pendentes são resolvidas e lembretes desconhecidos
     * perdem a autorização.
     */
    fun sincronizarAutorizacoes(escopoConta: String, vigentes: Map<String, Long>): Boolean =
        synchronized(lock) {
            if (estadoAutorizacaoIncerto) return false
            if (!prefs.getBoolean(KEY_AUTORIZADO, false)) return false
            if (escopoConta != (prefs.getString(KEY_ESCOPO_ATIVO, "") ?: "")) return false
            val atuais = lerAutorizacoesJsonSeguro() ?: return false
            val novas = JSONObject()
            val prefixo = "$escopoConta$SEP"
            val keys = atuais.keys()
            while (keys.hasNext()) {
                val k = keys.next()
                if (!k.startsWith(prefixo)) novas.put(k, atuais.get(k))
            }
            for ((lembreteId, revisao) in vigentes) {
                if (revisao > 0L) {
                    novas.put(
                        chaveAutorizacao(escopoConta, lembreteId),
                        JSONObject().put("rev", revisao).put("pend", 0L),
                    )
                }
            }
            return prefs.edit().putString(KEY_AUTORIZACOES, novas.toString()).commit()
        }

    fun listarAutorizacoes(escopoConta: String): Map<String, AutorizacaoLembrete> =
        synchronized(lock) {
            val autorizacoes = lerAutorizacoesJsonSeguro() ?: return emptyMap()
            val prefixo = "$escopoConta$SEP"
            val mapa = linkedMapOf<String, AutorizacaoLembrete>()
            val keys = autorizacoes.keys()
            while (keys.hasNext()) {
                val k = keys.next()
                if (!k.startsWith(prefixo)) continue
                val obj = autorizacoes.optJSONObject(k) ?: continue
                mapa[k.substring(prefixo.length)] =
                    AutorizacaoLembrete(obj.optLong("rev", 0L), obj.optLong("pend", 0L))
            }
            return mapa
        }

    // ---------------------------------------------------------------------
    // Protocolo de restauração de backup (bloqueio durável por escopo).
    //
    //   PREPARADA  -> bloqueado: restauração iniciada, Drift ainda não confirmado.
    //   CONFIRMADA -> bloqueado: Drift confirmado; autorizações anteriores revogadas.
    //   PUBLICANDO -> liberado: autorizações vigentes preparadas; o registro
    //                 permanece (referência durável) até a reconciliação do
    //                 Drift concluir (finalizar).
    //
    // O registro é por escopo, sobrevive a logout/novo login (invalidarSessao e
    // ativarSessao NUNCA o tocam), à morte do processo e à reinicialização.
    // Toda operação exige token E sessão (escopo ativo + geração) coerentes.
    // ---------------------------------------------------------------------

    data class RestauracaoPendente(
        val escopoConta: String,
        val token: String,
        /** `geracao_restauracao` do Drift lido ANTES do bloqueio. */
        val geracaoDrift: Long,
        val fase: String,
    )

    enum class ResultadoRestauracao(val codigo: String) {
        OK("ok"),
        JA_EXISTENTE("jaExistente"),
        FALHA_PERSISTENCIA("falhaPersistencia"),
        SESSAO_INVALIDA("sessaoInvalida"),
        TOKEN_INVALIDO("tokenInvalido"),
        FASE_INVALIDA("faseInvalida"),
        INEXISTENTE("inexistente"),
        ESTADO_INCERTO("estadoIncerto"),
    }

    /**
     * `true` se publicações, promoções e rearmes autônomos do [escopoConta] devem
     * ser retidos: registro em PREPARADA/CONFIRMADA, registro ilegível ou
     * divergência memória/disco na última gravação do registro (fail-closed).
     */
    fun bloqueioRestauracaoAtivo(escopoConta: String): Boolean = synchronized(lock) {
        if (restauracaoDivergente) return true
        val mapa = lerRestauracoesJsonSeguro() ?: return true
        // Ausência da chave é o único caso "sem restauração". Entrada presente que
        // não seja um registro válido (nulo, texto, lista, token vazio, fase ou
        // geração inválidas) é corrupção: fail-closed (bloqueado).
        if (!mapa.has(escopoConta)) return false
        val obj = entradaValida(mapa.opt(escopoConta)) ?: return true
        return obj.getString("fase") != FASE_PUBLICANDO
    }

    /**
     * Registro bem formado: objeto com `token` texto não vazio, `fase` conhecida
     * (texto) e `g` numérico inteiro >= 0. Qualquer outra forma devolve `null`.
     */
    private fun entradaValida(bruto: Any?): JSONObject? {
        val obj = bruto as? JSONObject ?: return null
        val token = obj.opt("token") as? String
        val fase = obj.opt("fase") as? String
        val g = obj.opt("g")
        val gValida = (g is Int || g is Long) && (g as Number).toLong() >= 0L
        if (token.isNullOrBlank() || fase == null || fase !in FASES_RESTAURACAO || !gValida) return null
        return obj
    }

    /** Diagnóstico do registro de restauração do [escopoConta] (sem expor dados). */
    enum class DiagnosticoRestauracao(val codigo: String) {
        NENHUMA("nenhuma"),
        PREPARADA("preparada"),
        CONFIRMADA("confirmada"),
        PUBLICANDO("publicando"),
        REGISTRO_ILEGIVEL("registroIlegivel"),
        ENTRADA_MALFORMADA("entradaMalformada"),
        DIVERGENCIA_MEMORIA_DISCO("divergenciaMemoriaDisco"),
    }

    fun diagnosticarRestauracao(escopoConta: String): DiagnosticoRestauracao =
        synchronized(lock) {
            val mapa = lerRestauracoesJsonSeguro() ?: return DiagnosticoRestauracao.REGISTRO_ILEGIVEL
            if (restauracaoDivergente) return DiagnosticoRestauracao.DIVERGENCIA_MEMORIA_DISCO
            if (!mapa.has(escopoConta)) return DiagnosticoRestauracao.NENHUMA
            val obj = entradaValida(mapa.opt(escopoConta))
                ?: return DiagnosticoRestauracao.ENTRADA_MALFORMADA
            when (obj.getString("fase")) {
                FASE_PREPARADA -> DiagnosticoRestauracao.PREPARADA
                FASE_CONFIRMADA -> DiagnosticoRestauracao.CONFIRMADA
                else -> DiagnosticoRestauracao.PUBLICANDO
            }
        }

    /** Retém (sem cancelar nem consumir) o alarme que corresponde exatamente ao registro. */
    fun reterAlarmeSeCorresponde(
        id: Int,
        escopoConta: String,
        geracaoSessaoRecebida: Long,
        lembreteId: String,
        estagio: String,
        revisao: Long,
    ): Boolean = synchronized(lock) {
        val agendamentos = lerAgendamentosJsonSeguro() ?: return false
        val obj = agendamentos.optJSONObject(id.toString()) ?: return false
        val mesmo = obj.optString("escopoConta") == escopoConta &&
            obj.optLong("geracaoSessao") == geracaoSessaoRecebida &&
            obj.optString("lembreteId") == lembreteId &&
            obj.optString("estagio") == estagio &&
            obj.optLong("revisao", 0L) == revisao &&
            obj.optLong("entregueEmUtcMs", 0L) <= 0L
        if (!mesmo) return false
        return reterAlarme(id)
    }

    /** Registro do escopo e indicador de estado incerto (ilegível ou divergente). */
    fun obterRestauracao(escopoConta: String): Pair<RestauracaoPendente?, Boolean> =
        synchronized(lock) {
            val mapa = lerRestauracoesJsonSeguro() ?: return Pair(null, true)
            val incerto = restauracaoDivergente
            if (!mapa.has(escopoConta)) return Pair(null, incerto)
            val obj = entradaValida(mapa.opt(escopoConta)) ?: return Pair(null, true)
            Pair(
                RestauracaoPendente(
                    escopoConta,
                    obj.getString("token"),
                    obj.getLong("g"),
                    obj.getString("fase"),
                ),
                incerto,
            )
        }

    /**
     * Regrava a chave inteira a partir do estado em memória (após divergência
     * memória/disco). `true` somente se o commit persistiu e a flag foi limpa.
     */
    fun ressincronizarRestauracoes(): Boolean = synchronized(lock) {
        val mapa = lerRestauracoesJsonSeguro() ?: return false
        gravarRestauracoes(mapa)
    }

    private fun sessaoCoerente(escopoConta: String, geracaoSessao: Long): Boolean =
        !estadoAutorizacaoIncerto &&
            prefs.getBoolean(KEY_AUTORIZADO, false) &&
            !prefs.getBoolean(KEY_LIMPEZA_PENDENTE, false) &&
            escopoConta.isNotEmpty() &&
            escopoConta == (prefs.getString(KEY_ESCOPO_ATIVO, "") ?: "") &&
            geracaoSessao > 0L &&
            geracaoSessao == prefs.getLong(KEY_GERACAO_SESSAO, 0L)

    private fun gravarRestauracoes(
        mapa: JSONObject,
        extra: (SharedPreferences.Editor) -> Unit = {},
    ): Boolean {
        val editor = prefs.edit().putString(KEY_RESTAURACOES, mapa.toString())
        extra(editor)
        val ok = editor.commit()
        // `commit() == false` pode deixar a memória do SharedPreferences à frente
        // do disco: enquanto uma gravação posterior não suceder, tudo é retido.
        restauracaoDivergente = !ok
        return ok
    }

    /** R1: persiste o bloqueio ANTES de qualquer alteração no Drift. */
    fun iniciarRestauracao(
        escopoConta: String,
        geracaoSessao: Long,
        token: String,
        geracaoDrift: Long,
    ): ResultadoRestauracao = synchronized(lock) {
        if (token.isBlank() || geracaoDrift < 0L) return ResultadoRestauracao.TOKEN_INVALIDO
        if (!sessaoCoerente(escopoConta, geracaoSessao)) return ResultadoRestauracao.SESSAO_INVALIDA
        if (restauracaoDivergente) return ResultadoRestauracao.ESTADO_INCERTO
        val mapa = lerRestauracoesJsonSeguro() ?: return ResultadoRestauracao.ESTADO_INCERTO
        if (mapa.has(escopoConta)) {
            return if (entradaValida(mapa.opt(escopoConta)) != null) {
                ResultadoRestauracao.JA_EXISTENTE
            } else {
                ResultadoRestauracao.ESTADO_INCERTO
            }
        }
        mapa.put(
            escopoConta,
            JSONObject().put("token", token).put("g", geracaoDrift).put("fase", FASE_PREPARADA),
        )
        return if (gravarRestauracoes(mapa)) {
            ResultadoRestauracao.OK
        } else {
            ResultadoRestauracao.FALHA_PERSISTENCIA
        }
    }

    private fun validarOperacaoRestauracao(
        escopoConta: String,
        geracaoSessao: Long,
        token: String,
    ): Pair<JSONObject?, ResultadoRestauracao> {
        if (!sessaoCoerente(escopoConta, geracaoSessao)) {
            return Pair(null, ResultadoRestauracao.SESSAO_INVALIDA)
        }
        // Sob divergência memória/disco as operações seguintes REGRAVAM a chave
        // inteira: um commit bem-sucedido ressincroniza o disco e limpa a flag.
        val mapa = lerRestauracoesJsonSeguro()
            ?: return Pair(null, ResultadoRestauracao.ESTADO_INCERTO)
        if (!mapa.has(escopoConta)) return Pair(null, ResultadoRestauracao.INEXISTENTE)
        val obj = entradaValida(mapa.opt(escopoConta))
            ?: return Pair(null, ResultadoRestauracao.ESTADO_INCERTO)
        if (token.isBlank() || obj.getString("token") != token) {
            return Pair(null, ResultadoRestauracao.TOKEN_INVALIDO)
        }
        return Pair(mapa, ResultadoRestauracao.OK)
    }

    /**
     * R2: o Drift foi confirmado. Em UM commit: fase = CONFIRMADA e revogação de
     * TODAS as autorizações do escopo (nenhuma identidade anterior permanece
     * válida). Idempotente para CONFIRMADA/PUBLICANDO.
     */
    fun confirmarRestauracao(
        escopoConta: String,
        geracaoSessao: Long,
        token: String,
    ): ResultadoRestauracao = synchronized(lock) {
        val (mapa, res) = validarOperacaoRestauracao(escopoConta, geracaoSessao, token)
        if (mapa == null) return res
        val obj = mapa.getJSONObject(escopoConta)
        if (obj.optString("fase") != FASE_PREPARADA) return ResultadoRestauracao.OK
        val autorizacoes = lerAutorizacoesJsonSeguro() ?: return ResultadoRestauracao.ESTADO_INCERTO
        val restantes = JSONObject()
        val prefixo = "$escopoConta$SEP"
        val keys = autorizacoes.keys()
        while (keys.hasNext()) {
            val k = keys.next()
            if (!k.startsWith(prefixo)) restantes.put(k, autorizacoes.get(k))
        }
        obj.put("fase", FASE_CONFIRMADA)
        mapa.put(escopoConta, obj)
        return if (gravarRestauracoes(mapa) { it.putString(KEY_AUTORIZACOES, restantes.toString()) }) {
            ResultadoRestauracao.OK
        } else {
            ResultadoRestauracao.FALHA_PERSISTENCIA
        }
    }

    /** Libera a publicação (CONFIRMADA -> PUBLICANDO). O registro NÃO é removido. */
    fun liberarRestauracao(
        escopoConta: String,
        geracaoSessao: Long,
        token: String,
    ): ResultadoRestauracao = synchronized(lock) {
        val (mapa, res) = validarOperacaoRestauracao(escopoConta, geracaoSessao, token)
        if (mapa == null) return res
        val obj = mapa.getJSONObject(escopoConta)
        when (obj.optString("fase")) {
            FASE_PUBLICANDO -> return ResultadoRestauracao.OK
            FASE_CONFIRMADA -> Unit
            else -> return ResultadoRestauracao.FASE_INVALIDA
        }
        obj.put("fase", FASE_PUBLICANDO)
        mapa.put(escopoConta, obj)
        return if (gravarRestauracoes(mapa)) {
            ResultadoRestauracao.OK
        } else {
            ResultadoRestauracao.FALHA_PERSISTENCIA
        }
    }

    /** Remove o registro: reconciliação do Drift concluída (somente em PUBLICANDO). */
    fun finalizarRestauracao(
        escopoConta: String,
        geracaoSessao: Long,
        token: String,
    ): ResultadoRestauracao = synchronized(lock) {
        val (mapa, res) = validarOperacaoRestauracao(escopoConta, geracaoSessao, token)
        if (mapa == null) return res
        if (mapa.getJSONObject(escopoConta).optString("fase") != FASE_PUBLICANDO) {
            return ResultadoRestauracao.FASE_INVALIDA
        }
        mapa.remove(escopoConta)
        return if (gravarRestauracoes(mapa)) {
            ResultadoRestauracao.OK
        } else {
            ResultadoRestauracao.FALHA_PERSISTENCIA
        }
    }

    /** Restauração NÃO confirmada no Drift (somente em PREPARADA): remove o bloqueio. */
    fun cancelarRestauracao(
        escopoConta: String,
        geracaoSessao: Long,
        token: String,
    ): ResultadoRestauracao = synchronized(lock) {
        val (mapa, res) = validarOperacaoRestauracao(escopoConta, geracaoSessao, token)
        if (mapa == null) return res
        if (mapa.getJSONObject(escopoConta).optString("fase") != FASE_PREPARADA) {
            return ResultadoRestauracao.FASE_INVALIDA
        }
        mapa.remove(escopoConta)
        return if (gravarRestauracoes(mapa)) {
            ResultadoRestauracao.OK
        } else {
            ResultadoRestauracao.FALHA_PERSISTENCIA
        }
    }

    private fun lerRestauracoesJsonSeguro(): JSONObject? {
        val bruto = prefs.getString(KEY_RESTAURACOES, null) ?: return JSONObject()
        return try {
            JSONObject(bruto)
        } catch (_: Exception) {
            null
        }
    }

    // ---------------------------------------------------------------------
    // Retenção, retentativas e esgotamento (alarmes por data).
    // ---------------------------------------------------------------------

    /** Marca durável: o alarme disparou durante uma transição e foi retido. */
    fun reterAlarme(id: Int): Boolean = atualizarRegistro(id) { it.put("retido", true) }

    fun limparRetencao(id: Int): Boolean = atualizarRegistro(id) {
        it.put("retido", false)
        it.put("tentativas", 0)
        it.put("esgotado", false)
    }

    fun registrarTentativaFalha(id: Int, tentativa: Int, esgotado: Boolean): Boolean =
        atualizarRegistro(id) {
            it.put("tentativas", tentativa)
            it.put("esgotado", esgotado)
        }

    private fun atualizarRegistro(id: Int, bloco: (JSONObject) -> Unit): Boolean =
        synchronized(lock) {
            val agendamentos = lerAgendamentosJsonSeguro() ?: return false
            val obj = agendamentos.optJSONObject(id.toString()) ?: return false
            bloco(obj)
            agendamentos.put(id.toString(), obj)
            return prefs.edit().putString(KEY_AGENDAMENTOS, agendamentos.toString()).commit()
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
                    "revisao" to it.revisao,
                )
            }
        val pendentes = registros
            .filter { it.entregueEmUtcMs <= 0L && it.criterio == "data" }
            .map { it.id }
        val intencoes = listarIntencoes()
        val escopo = escopoAtivo
        val autorizacoes = listarAutorizacoes(escopo).map {
            mapOf(
                "lembreteId" to it.key,
                "revisao" to it.value.revisao,
                "pendente" to it.value.pendente,
            )
        }
        return mapOf(
            "escopoAtivo" to escopo,
            "geracaoSessao" to geracaoSessao,
            "autorizado" to autorizado,
            "limpezaPendente" to limpezaPendente,
            "agendadosPendentesIds" to pendentes,
            "entregasConfirmadas" to entregas,
            "intencoesPendentes" to intencoes.map {
                mapOf(
                    "id" to it.id,
                    "escopoConta" to it.escopoConta,
                    "lembreteId" to it.lembreteId,
                    "criterio" to it.criterio,
                    "estagio" to it.estagio,
                    "revisao" to it.revisao,
                )
            },
            "retidosIds" to registros.filter { it.retido }.map { it.id },
            "esgotadosIds" to registros.filter { it.esgotado }.map { it.id },
            "autorizacoes" to autorizacoes,
            // Todo id conhecido pela camada nativa: nunca pode ser realocado.
            "idsReservados" to (registros.map { it.id } + intencoes.map { it.id }).distinct(),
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

    private fun lerIntencoesJsonSeguro(): JSONObject? {
        val bruto = prefs.getString(KEY_INTENCOES, null) ?: return JSONObject()
        return try {
            JSONObject(bruto)
        } catch (_: Exception) {
            null
        }
    }

    private fun lerAutorizacoesJsonSeguro(): JSONObject? {
        val bruto = prefs.getString(KEY_AUTORIZACOES, null) ?: return JSONObject()
        return try {
            JSONObject(bruto)
        } catch (_: Exception) {
            null
        }
    }

    private fun revisaoVigenteInterno(escopoConta: String, lembreteId: String, revisao: Long): Boolean {
        if (revisao <= 0L) return false
        val obj = lerAutorizacoesJsonSeguro()
            ?.optJSONObject(chaveAutorizacao(escopoConta, lembreteId)) ?: return false
        return obj.optLong("rev", 0L) == revisao && obj.optLong("pend", 0L) == 0L
    }

    private fun emTransicaoInterno(escopoConta: String, lembreteId: String): Boolean {
        val obj = lerAutorizacoesJsonSeguro()
            ?.optJSONObject(chaveAutorizacao(escopoConta, lembreteId)) ?: return false
        return obj.optLong("pend", 0L) != 0L
    }

    private fun chaveAutorizacao(escopoConta: String, lembreteId: String): String =
        "$escopoConta$SEP$lembreteId"

    /** Chave de emissão por (escopo, lembrete, estágio, REVISÃO): A → B → A nunca reutiliza a emissão. */
    private fun chaveEmissao(
        escopoConta: String,
        lembreteId: String,
        estagio: String,
        revisao: Long,
    ): String = "$escopoConta$SEP$lembreteId$SEP$estagio$SEP$revisao"

    private fun intencaoParaJson(i: Intencao): JSONObject = JSONObject().apply {
        put("id", i.id)
        put("escopoConta", i.escopoConta)
        put("geracaoSessao", i.geracaoSessao)
        put("lembreteId", i.lembreteId)
        put("criterio", i.criterio)
        put("estagio", i.estagio)
        put("revisao", i.revisao)
        put("tentativaEmUtcMs", i.tentativaEmUtcMs)
    }

    private fun intencaoDeJson(obj: JSONObject): Intencao? {
        val id = obj.optInt("id", -1)
        if (id !in 1..MAX_ID_ANDROID) return null
        return Intencao(
            id = id,
            escopoConta = obj.optString("escopoConta", ""),
            geracaoSessao = obj.optLong("geracaoSessao", 0L),
            lembreteId = obj.optString("lembreteId", ""),
            criterio = obj.optString("criterio", "data"),
            estagio = obj.optString("estagio", ""),
            revisao = obj.optLong("revisao", 0L),
            tentativaEmUtcMs = obj.optLong("tentativaEmUtcMs", 0L),
        )
    }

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
        put("revisao", r.revisao)
        put("retido", r.retido)
        put("tentativas", r.tentativas)
        put("esgotado", r.esgotado)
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
            revisao = obj.optLong("revisao", 0L),
            retido = obj.optBoolean("retido", false),
            tentativas = obj.optInt("tentativas", 0),
            esgotado = obj.optBoolean("esgotado", false),
        )
    }

    companion object {
        const val MAX_ID_ANDROID = Int.MAX_VALUE
        internal val lock = Any()

        @Volatile
        internal var estadoAutorizacaoIncerto: Boolean = false

        @Volatile
        private var ultimaGeracaoConhecida: Long = 0L

        /** A última gravação do registro de restauração falhou (memória pode divergir do disco). */
        @Volatile
        internal var restauracaoDivergente: Boolean = false

        internal fun resetarEstadoMemoriaParaTeste() = synchronized(lock) {
            restauracaoDivergente = false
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
        private const val KEY_AUTORIZACOES = "autorizacoes_lembrete_json"
        private const val KEY_INTENCOES = "intencoes_json"
        private const val KEY_RESTAURACOES = "restauracoes_json"
        const val FASE_PREPARADA = "PREPARADA"
        const val FASE_CONFIRMADA = "CONFIRMADA"
        const val FASE_PUBLICANDO = "PUBLICANDO"
        private val FASES_RESTAURACAO = setOf(FASE_PREPARADA, FASE_CONFIRMADA, FASE_PUBLICANDO)
        private const val SEP = "\u001e"
    }
}
