package com.meusveiculos.meus_veiculos

import android.Manifest
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import java.util.Calendar
import java.util.TimeZone

/**
 * Gerenciador nativo Android de notificações de lembretes.
 *
 * - Usa exclusivamente alarmes inexatos (`AlarmManager.setAndAllowWhileIdle`),
 *   sem `SCHEDULE_EXACT_ALARM` e sem `INTERNET`.
 * - Exibe exclusivamente texto genérico ("Você tem um lembrete. Abra o
 *   MeusVeiculos para consultar."), sem dados pessoais, placa, veículo,
 *   quilometragem ou título específico do lembrete.
 * - Protege todas as operações críticas de autorização, publicação, registro e
 *   revogação com um lock compartilhado ([NotificacoesLembretesStore.lock]).
 * - Opera em modo fail-closed sempre que `commit()` falhar ou o estado de
 *   autorização estiver incerto.
 * - Registra publicação aceita pelo Android (`NotificationManager.notify`),
 *   sem presumir leitura ou visualização efetiva pelo usuário.
 */
object NotificacoesLembretesManager {

    internal interface Plataforma {
        fun criarStore(context: Context): NotificacoesLembretesStore
        fun temPermissaoNotificacao(context: Context): Boolean
        fun agendarAlarme(
            context: Context,
            registro: NotificacoesLembretesStore.RegistroAgendamento,
        ): Boolean

        /** Agenda o alarme de retentativa (cinco minutos) levando o contador de falhas no próprio PendingIntent. */
        fun agendarRetentativa(
            context: Context,
            registro: NotificacoesLembretesStore.RegistroAgendamento,
            tentativa: Int,
        ): Boolean = agendarAlarme(context, registro)

        fun cancelarAlarme(context: Context, id: Int)

        /**
         * Indica se há notificação ativa com [id] na bandeja. A AUSÊNCIA nunca
         * prova que a notificação não foi exibida (o usuário pode tê-la dispensado).
         */
        fun notificacaoAtiva(context: Context, id: Int): Boolean = false
        fun publicarNotificacaoGenerica(context: Context, id: Int): Boolean
        fun cancelarNotificacao(context: Context, id: Int)
        fun cancelarTodasNotificacoes(context: Context)
        fun agoraMs(): Long
        fun fusoAtual(): TimeZone
    }

    private object PlataformaAndroidPadrao : Plataforma {
        override fun criarStore(context: Context): NotificacoesLembretesStore =
            NotificacoesLembretesStore(context)

        override fun temPermissaoNotificacao(context: Context): Boolean {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                val concedida = ContextCompat.checkSelfPermission(
                    context,
                    Manifest.permission.POST_NOTIFICATIONS,
                ) == PackageManager.PERMISSION_GRANTED
                if (!concedida) return false
            }
            return NotificationManagerCompat.from(context).areNotificationsEnabled()
        }

        override fun agendarAlarme(
            context: Context,
            registro: NotificacoesLembretesStore.RegistroAgendamento,
        ): Boolean {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
                ?: return false
            val pi = criarPendingIntentAlarme(context, registro)
            alarmManager.setAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                registro.dispararEmUtcMs,
                pi,
            )
            return true
        }

        override fun agendarRetentativa(
            context: Context,
            registro: NotificacoesLembretesStore.RegistroAgendamento,
            tentativa: Int,
        ): Boolean {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
                ?: return false
            val pi = criarPendingIntentAlarme(context, registro, tentativa)
            alarmManager.setAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                registro.dispararEmUtcMs,
                pi,
            )
            return true
        }

        override fun notificacaoAtiva(context: Context, id: Int): Boolean {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return false
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                ?: return false
            return manager.activeNotifications.any { it.id == id }
        }

        override fun cancelarAlarme(context: Context, id: Int) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
                ?: return
            val intent = Intent(context.applicationContext, LembreteAlarmeReceiver::class.java).apply {
                action = ACTION_DISPARAR_LEMBRETE
            }
            val pi = PendingIntent.getBroadcast(
                context.applicationContext,
                id,
                intent,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
            )
            if (pi != null) {
                alarmManager.cancel(pi)
                pi.cancel()
            }
        }

        override fun publicarNotificacaoGenerica(context: Context, id: Int): Boolean {
            if (!temPermissaoNotificacao(context)) return false
            val launchIntent = Intent(context.applicationContext, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val contentIntent = PendingIntent.getActivity(
                context.applicationContext,
                id,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            val notificacao = NotificationCompat.Builder(context.applicationContext, CANAL_ID)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(TITULO_GENERICO)
                .setContentText(CORPO_GENERICO)
                .setStyle(NotificationCompat.BigTextStyle().bigText(CORPO_GENERICO))
                .setPriority(NotificationCompat.PRIORITY_DEFAULT)
                .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
                .setAutoCancel(true)
                // Republicação com o mesmo id substitui a notificação sem novo alerta.
                .setOnlyAlertOnce(true)
                .setContentIntent(contentIntent)
                .build()
            return try {
                NotificationManagerCompat.from(context.applicationContext).notify(id, notificacao)
                true
            } catch (_: SecurityException) {
                false
            }
        }

        override fun cancelarNotificacao(context: Context, id: Int) {
            NotificationManagerCompat.from(context).cancel(id)
        }

        override fun cancelarTodasNotificacoes(context: Context) {
            NotificationManagerCompat.from(context).cancelAll()
        }

        override fun agoraMs(): Long = System.currentTimeMillis()

        override fun fusoAtual(): TimeZone = TimeZone.getDefault()
    }

    @Volatile
    internal var plataforma: Plataforma = PlataformaAndroidPadrao

    internal fun restaurarPlataformaPadrao() {
        plataforma = PlataformaAndroidPadrao
    }

    const val CANAL_ID = "lembretes_veiculos"
    const val CANAL_NOME = "Lembretes e vencimentos"
    const val CANAL_DESCRICAO = "Avisos locais de lembretes e vencimentos"
    const val TITULO_GENERICO = "Meus Veículos"
    const val CORPO_GENERICO = "Você tem um lembrete. Abra o MeusVeiculos para consultar."

    const val ACTION_DISPARAR_LEMBRETE = "com.meusveiculos.meus_veiculos.DISPARAR_LEMBRETE"
    const val EXTRA_ID = "id"
    const val EXTRA_ESCOPO = "escopoConta"
    const val EXTRA_GERACAO = "geracaoSessao"
    const val EXTRA_LEMBRETE_ID = "lembreteId"
    const val EXTRA_ESTAGIO = "estagio"
    const val EXTRA_REVISAO = "revisaoCriterios"
    const val EXTRA_TENTATIVA = "tentativa"

    /** Retentativa automática após falha de publicação no receiver: 5 min, no máximo 3 vezes. */
    const val RETENTATIVA_MS = 5L * 60_000L
    const val MAX_RETENTATIVAS = 3

    fun garantirCanal(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            ?: return
        val canal = NotificationChannel(
            CANAL_ID,
            CANAL_NOME,
            NotificationManager.IMPORTANCE_DEFAULT,
        ).apply {
            description = CANAL_DESCRICAO
            lockscreenVisibility = Notification.VISIBILITY_PRIVATE
        }
        manager.createNotificationChannel(canal)
    }

    fun temPermissaoNotificacao(context: Context): Boolean =
        plataforma.temPermissaoNotificacao(context)

    fun ativarSessao(context: Context, escopoConta: String): Long =
        synchronized(NotificacoesLembretesStore.lock) {
            garantirCanal(context)
            val store = plataforma.criarStore(context)
            if (store.limpezaPendente) {
                val recuperou = recuperarLimpezaPendenteInterno(context, store)
                if (!recuperou) {
                    // Fail-closed: não ativa nova sessão enquanto limpeza anterior não concluiu.
                    return -1L
                }
            }
            store.ativarSessao(escopoConta)
        }

    fun agendar(
        context: Context,
        id: Int,
        escopoConta: String,
        geracaoSessao: Long,
        lembreteId: String,
        estagio: String,
        dispararEmUtcMs: Long,
        fusoIana: String,
        dataAno: Int,
        dataMes: Int,
        dataDia: Int,
        horaMinutos: Int,
        revisao: Long,
    ): Boolean = synchronized(NotificacoesLembretesStore.lock) {
        if (id !in 1..NotificacoesLembretesStore.MAX_ID_ANDROID) return false
        garantirCanal(context)
        val store = plataforma.criarStore(context)
        val registro = NotificacoesLembretesStore.RegistroAgendamento(
            id = id,
            escopoConta = escopoConta,
            geracaoSessao = geracaoSessao,
            lembreteId = lembreteId,
            criterio = "data",
            estagio = estagio,
            dispararEmUtcMs = dispararEmUtcMs,
            fusoIana = fusoIana,
            dataAno = dataAno,
            dataMes = dataMes,
            dataDia = dataDia,
            horaMinutos = horaMinutos,
            entregueEmUtcMs = 0L,
            revisao = revisao,
        )
        if (!store.registrarAgendamento(registro)) {
            return false
        }
        val agendou = try {
            plataforma.agendarAlarme(context, registro)
        } catch (_: Throwable) {
            false
        }
        if (!agendou) {
            // Rollback: evita registro fantasma no store quando AlarmManager falha.
            store.removerAgendamento(id)
            return false
        }
        return true
    }

    enum class ResultadoExibicao(val codigo: String) {
        PUBLICADA("publicada"),

        /**
         * O Android aceitou a notificação, mas a confirmação DURÁVEL (commit) falhou.
         * Nunca é sucesso durável: a intenção persiste e é resolvida na recuperação.
         */
        PUBLICADA_NAO_CONFIRMADA("publicadaNaoConfirmada"),
        JA_REGISTRADA("jaRegistrada"),
        SEM_PERMISSAO("semPermissao"),
        SESSAO_INVALIDA("sessaoInvalida"),
        REVISAO_OBSOLETA("revisaoObsoleta"),

        /** Restauração de backup pendente: nenhuma publicação até a liberação. */
        RESTAURACAO_PENDENTE("restauracaoPendente"),
        FALHA("falha"),
    }

    fun exibirAgora(
        context: Context,
        id: Int,
        escopoConta: String,
        geracaoSessao: Long,
        lembreteId: String,
        estagio: String,
        revisao: Long,
    ): Boolean = exibirAgoraDetalhado(
        context,
        id,
        escopoConta,
        geracaoSessao,
        lembreteId,
        estagio,
        revisao,
    ) == ResultadoExibicao.PUBLICADA

    private enum class DesfechoPublicacao {
        CONFIRMADA,
        NAO_CONFIRMADA,
        NAO_PUBLICADA,
        SEM_PERMISSAO,
        INTENCAO_FALHOU,
    }

    /**
     * Protocolo intenção durável → publicação → confirmação durável. Nunca
     * devolve [DesfechoPublicacao.CONFIRMADA] sem o `commit()` da entrega.
     * Não existe transação atômica entre `notify` e `SharedPreferences`: a
     * garantia é *at-least-once*, nunca *exactly-once*.
     */
    private fun publicarComIntencao(
        context: Context,
        store: NotificacoesLembretesStore,
        intencao: NotificacoesLembretesStore.Intencao,
    ): DesfechoPublicacao {
        val temPermissao = try {
            plataforma.temPermissaoNotificacao(context)
        } catch (_: Throwable) {
            true
        }
        if (!temPermissao) return DesfechoPublicacao.SEM_PERMISSAO
        if (!store.registrarIntencao(intencao)) return DesfechoPublicacao.INTENCAO_FALHOU
        val exibiu = try {
            plataforma.publicarNotificacaoGenerica(context, intencao.id)
        } catch (_: Throwable) {
            false
        }
        if (!exibiu) {
            store.removerIntencao(intencao.id)
            return DesfechoPublicacao.NAO_PUBLICADA
        }
        val confirmou = store.registrarEntrega(
            id = intencao.id,
            escopoConta = intencao.escopoConta,
            geracaoSessaoAtual = intencao.geracaoSessao,
            lembreteId = intencao.lembreteId,
            criterio = intencao.criterio,
            estagio = intencao.estagio,
            entregueEmUtcMs = plataforma.agoraMs(),
            revisao = intencao.revisao,
        )
        return if (confirmou) DesfechoPublicacao.CONFIRMADA else DesfechoPublicacao.NAO_CONFIRMADA
    }

    /**
     * Igual a [exibirAgora], mas distingue o motivo: publicada, publicada sem
     * confirmação durável, emissão já registrada, permissão indisponível,
     * sessão inválida, revisão obsoleta ou falha.
     */
    fun exibirAgoraDetalhado(
        context: Context,
        id: Int,
        escopoConta: String,
        geracaoSessao: Long,
        lembreteId: String,
        estagio: String,
        revisao: Long,
    ): ResultadoExibicao = synchronized(NotificacoesLembretesStore.lock) {
        if (id !in 1..NotificacoesLembretesStore.MAX_ID_ANDROID) return ResultadoExibicao.FALHA
        garantirCanal(context)
        val store = plataforma.criarStore(context)
        when (store.diagnosticarExibicao(id, escopoConta, geracaoSessao, lembreteId, estagio, revisao)) {
            NotificacoesLembretesStore.DiagnosticoExibicao.OK -> Unit
            NotificacoesLembretesStore.DiagnosticoExibicao.SESSAO_INVALIDA ->
                return ResultadoExibicao.SESSAO_INVALIDA
            NotificacoesLembretesStore.DiagnosticoExibicao.REVISAO_OBSOLETA ->
                return ResultadoExibicao.REVISAO_OBSOLETA
            NotificacoesLembretesStore.DiagnosticoExibicao.JA_REGISTRADA ->
                return ResultadoExibicao.JA_REGISTRADA
            NotificacoesLembretesStore.DiagnosticoExibicao.FALHA -> return ResultadoExibicao.FALHA
            NotificacoesLembretesStore.DiagnosticoExibicao.RESTAURACAO_PENDENTE ->
                return ResultadoExibicao.RESTAURACAO_PENDENTE
        }
        val desfecho = publicarComIntencao(
            context,
            store,
            NotificacoesLembretesStore.Intencao(
                id = id,
                escopoConta = escopoConta,
                geracaoSessao = geracaoSessao,
                lembreteId = lembreteId,
                criterio = "odometro",
                estagio = estagio,
                revisao = revisao,
                tentativaEmUtcMs = plataforma.agoraMs(),
            ),
        )
        return when (desfecho) {
            DesfechoPublicacao.CONFIRMADA -> ResultadoExibicao.PUBLICADA
            DesfechoPublicacao.NAO_CONFIRMADA -> ResultadoExibicao.PUBLICADA_NAO_CONFIRMADA
            DesfechoPublicacao.SEM_PERMISSAO -> ResultadoExibicao.SEM_PERMISSAO
            DesfechoPublicacao.NAO_PUBLICADA,
            DesfechoPublicacao.INTENCAO_FALHOU,
            -> ResultadoExibicao.FALHA
        }
    }

    fun cancelar(context: Context, id: Int): Boolean = synchronized(NotificacoesLembretesStore.lock) {
        if (id !in 1..NotificacoesLembretesStore.MAX_ID_ANDROID) return false
        val store = plataforma.criarStore(context)
        var falhouAlarme = false
        var falhouNotificacao = false
        try {
            plataforma.cancelarAlarme(context, id)
        } catch (_: Throwable) {
            falhouAlarme = true
        }
        try {
            plataforma.cancelarNotificacao(context, id)
        } catch (_: Throwable) {
            falhouNotificacao = true
        }
        if (falhouAlarme) {
            return false
        }
        val removeuIntencao = store.removerIntencao(id)
        val removeu = store.removerAgendamento(id)
        return removeu && removeuIntencao && !falhouNotificacao
    }

    /**
     * Cancela todos os alarmes registrados e todas as notificações. Retorna
     * `true` SOMENTE se cada cancelamento individual, a remoção dos registros,
     * o `cancelAll` e a persistência das pendências foram bem-sucedidos.
     *
     * Falhas individuais preservam o registro (referência de recuperação) e o id
     * é persistido em `ids_pendentes_limpeza`; se essa persistência falhar a
     * operação falha (o chamador preserva as referências do Drift).
     */
    fun cancelarTodas(context: Context): Boolean = synchronized(NotificacoesLembretesStore.lock) {
        val store = plataforma.criarStore(context)
        val falhas = mutableListOf<Int>()
        for (reg in store.listarAgendamentos()) {
            val cancelou = try {
                plataforma.cancelarAlarme(context, reg.id)
                true
            } catch (_: Throwable) {
                false
            }
            if (!cancelou || !store.removerAgendamento(reg.id)) falhas.add(reg.id)
        }
        for (intencao in store.listarIntencoes()) {
            val removeu = try {
                plataforma.cancelarNotificacao(context, intencao.id)
                store.removerIntencao(intencao.id)
            } catch (_: Throwable) {
                false
            }
            if (!removeu) falhas.add(intencao.id)
        }
        val cancelAllOk = try {
            plataforma.cancelarTodasNotificacoes(context)
            true
        } catch (_: Throwable) {
            false
        }
        if (falhas.isNotEmpty() || !cancelAllOk) {
            // Persiste as referências pendentes (e mantém limpezaPendente): se não
            // for possível persistir, a falha é igualmente reportada.
            store.adicionarIdsPendentesLimpeza(falhas)
            return false
        }
        return true
    }

    /**
     * Invalida a autorização persistente imediatamente (commit síncrono) e
     * tenta cancelar alarmes e notificações da sessão encerrada.
     *
     * Nunca reporta "limpo" ou "limpoPorFallback" se:
     * - a persistência da revogação (`commit()`) falhar;
     * - algum cancelamento de alarme no `AlarmManager` falhar;
     * - `cancelAll()` na bandeja de notificações falhar;
     * - `marcarLimpezaConcluida()` falhar no `commit()`.
     *
     * Retorna: "limpo", "limpoPorFallback" ou "falhaPendente".
     */
    fun invalidarSessaoELimpar(
        context: Context,
        escopoAnterior: String?,
        proximoEscopo: String?,
    ): Map<String, Any> = synchronized(NotificacoesLembretesStore.lock) {
        val store = plataforma.criarStore(context)
        // Passo 1 (crítico): revoga autorização em disco ANTES de chamar APIs externas.
        val invalidacao = store.invalidarSessao(escopoAnterior, proximoEscopo)

        val idsAlarmePendentes = mutableListOf<Int>()
        var houveFalhaNotificacaoIndividual = false
        for (id in invalidacao.idsParaCancelar) {
            try {
                plataforma.cancelarAlarme(context, id)
            } catch (_: Throwable) {
                idsAlarmePendentes.add(id)
            }
            try {
                plataforma.cancelarNotificacao(context, id)
            } catch (_: Throwable) {
                houveFalhaNotificacaoIndividual = true
            }
        }

        var cancelAllOk = false
        try {
            plataforma.cancelarTodasNotificacoes(context)
            cancelAllOk = true
        } catch (_: Throwable) {
            cancelAllOk = false
        }

        // Fail-closed: qualquer falha de persistência, cancelamento de alarme
        // ou limpeza da bandeja mantém limpezaPendente = true.
        if (!invalidacao.persistido || idsAlarmePendentes.isNotEmpty() || !cancelAllOk) {
            store.atualizarIdsPendentesLimpeza(idsAlarmePendentes)
            return mapOf(
                "resultado" to "falhaPendente",
                "geracaoSessao" to invalidacao.novaGeracao,
            )
        }

        val marcouConcluida = store.marcarLimpezaConcluida()
        if (!marcouConcluida) {
            return mapOf(
                "resultado" to "falhaPendente",
                "geracaoSessao" to invalidacao.novaGeracao,
            )
        }

        val resultado = if (houveFalhaNotificacaoIndividual) "limpoPorFallback" else "limpo"
        return mapOf(
            "resultado" to resultado,
            "geracaoSessao" to invalidacao.novaGeracao,
        )
    }

    fun recuperarLimpezaPendente(context: Context): Boolean =
        synchronized(NotificacoesLembretesStore.lock) {
            val store = plataforma.criarStore(context)
            recuperarLimpezaPendenteInterno(context, store)
        }

    private fun recuperarLimpezaPendenteInterno(
        context: Context,
        store: NotificacoesLembretesStore,
    ): Boolean {
        if (!store.limpezaPendente) return true
        val idsPendentes = store.obterIdsPendentesLimpeza()
        val aindaPendentes = mutableListOf<Int>()
        for (id in idsPendentes) {
            try {
                plataforma.cancelarAlarme(context, id)
            } catch (_: Throwable) {
                aindaPendentes.add(id)
            }
        }
        val cancelAllOk = try {
            plataforma.cancelarTodasNotificacoes(context)
            true
        } catch (_: Throwable) {
            false
        }
        if (aindaPendentes.isNotEmpty() || !cancelAllOk) {
            store.atualizarIdsPendentesLimpeza(aindaPendentes)
            return false
        }
        return store.marcarLimpezaConcluida()
    }

    /**
     * Chamado pelo LembreteBootReceiver após BOOT_COMPLETED, MY_PACKAGE_REPLACED,
     * TIMEZONE_CHANGED ou TIME_SET.
     *
     * Nunca reagenda notificações de sessões encerradas, com limpeza pendente
     * ou em estado de autorização incerto (fail-closed).
     */
    fun reagendarAposBootOuTempo(context: Context) = synchronized(NotificacoesLembretesStore.lock) {
        val store = plataforma.criarStore(context)
        if (store.limpezaPendente) {
            recuperarLimpezaPendenteInterno(context, store)
        }
        if (!store.autorizado || store.limpezaPendente) {
            // Sessão encerrada ou estado incerto: garante remoção de qualquer agendamento residual.
            for (reg in store.listarAgendamentos()) {
                try {
                    plataforma.cancelarAlarme(context, reg.id)
                    store.removerAgendamento(reg.id)
                } catch (_: Throwable) {
                    // Mantém limpeza pendente se não conseguiu cancelar.
                }
            }
            return
        }

        garantirCanal(context)
        val escopoAtual = store.escopoAtivo
        val geracaoAtual = store.geracaoSessao
        val fusoAtual = plataforma.fusoAtual()
        val agoraMs = plataforma.agoraMs()

        for (reg in store.listarAgendamentos()) {
            if (reg.escopoConta != escopoAtual || reg.geracaoSessao != geracaoAtual) {
                try {
                    plataforma.cancelarAlarme(context, reg.id)
                    store.removerAgendamento(reg.id)
                } catch (_: Throwable) {
                }
                continue
            }
            if (reg.criterio != "data" || reg.entregueEmUtcMs > 0L) {
                continue
            }
            // Lembrete em transição de revisão: preserva o registro (e a retenção)
            // sem armar alarme; a recuperação pelo Dart decide.
            if (store.emTransicao(escopoAtual, reg.lembreteId)) continue
            // Restauração pendente: alarmes já retidos permanecem retidos (rearmados
            // uma vez na liberação); evita ciclos de reagendamento no boot.
            if ((reg.retido || reg.esgotado) && store.bloqueioRestauracaoAtivo(escopoAtual)) continue
            if (!store.revisaoVigente(escopoAtual, reg.lembreteId, reg.revisao)) {
                try {
                    plataforma.cancelarAlarme(context, reg.id)
                    store.removerAgendamento(reg.id)
                } catch (_: Throwable) {
                }
                continue
            }
            if (reg.retido || reg.esgotado || reg.tentativas > 0) store.limparRetencao(reg.id)
            val disparoRecalculadoMs =
                if (reg.dataAno > 0 && reg.dataMes in 1..12 && reg.dataDia in 1..31) {
                    val cal = Calendar.getInstance(fusoAtual).apply {
                        clear()
                        set(Calendar.YEAR, reg.dataAno)
                        set(Calendar.MONTH, reg.dataMes - 1)
                        set(Calendar.DAY_OF_MONTH, reg.dataDia)
                        set(Calendar.HOUR_OF_DAY, reg.horaMinutos / 60)
                        set(Calendar.MINUTE, reg.horaMinutos % 60)
                        set(Calendar.SECOND, 0)
                        set(Calendar.MILLISECOND, 0)
                    }
                    cal.timeInMillis
                } else {
                    reg.dispararEmUtcMs
                }

            if (disparoRecalculadoMs != reg.dispararEmUtcMs || fusoAtual.id != reg.fusoIana) {
                store.atualizarDisparoAgendamento(reg.id, disparoRecalculadoMs, fusoAtual.id)
            }
            val alvo = reg.copy(
                dispararEmUtcMs = maxOf(disparoRecalculadoMs, agoraMs),
                fusoIana = fusoAtual.id,
            )
            try {
                plataforma.agendarAlarme(context, alvo)
            } catch (_: Throwable) {
                // Melhor esforço no boot; próxima reconciliação reavalia.
            }
        }
    }

    enum class ResultadoAlarme {
        PUBLICADA,
        BLOQUEADA,

        /** Disparado durante transição de revisão: registro retido de forma durável. */
        RETIDA,
        NOVA_TENTATIVA_AGENDADA,

        /** Três retentativas esgotadas: o registro permanece para recuperação posterior. */
        ESGOTADA,
    }

    fun processarAlarmeRecebido(context: Context, intent: Intent): ResultadoAlarme =
        synchronized(NotificacoesLembretesStore.lock) {
            val id = intent.getIntExtra(EXTRA_ID, -1)
            val escopo = intent.getStringExtra(EXTRA_ESCOPO) ?: ""
            val geracao = intent.getLongExtra(EXTRA_GERACAO, -1L)
            val lembreteId = intent.getStringExtra(EXTRA_LEMBRETE_ID) ?: ""
            val estagio = intent.getStringExtra(EXTRA_ESTAGIO) ?: ""
            val revisao = intent.getLongExtra(EXTRA_REVISAO, 0L)
            val tentativa = intent.getIntExtra(EXTRA_TENTATIVA, 0)

            val store = plataforma.criarStore(context)
            if (store.bloqueioRestauracaoAtivo(escopo)) {
                // Restauração pendente: nenhuma publicação, promoção nem cancelamento.
                // O alarme que corresponde ao registro é RETIDO de forma durável e só
                // é rearmado (uma vez) na liberação ou no cancelamento da restauração.
                return if (store.reterAlarmeSeCorresponde(id, escopo, geracao, lembreteId, estagio, revisao)) {
                    ResultadoAlarme.RETIDA
                } else {
                    ResultadoAlarme.BLOQUEADA
                }
            }
            if (!store.podeEntregar(id, escopo, geracao, lembreteId, estagio, revisao)) {
                when (
                    store.classificarAlarmeBloqueado(id, escopo, geracao, lembreteId, estagio, revisao)
                ) {
                    NotificacoesLembretesStore.AcaoAlarmeBloqueado.IGNORAR -> {
                        // ID reutilizado por outra sessão/geração/lembrete: não toca no alarme nem no store.
                    }

                    NotificacoesLembretesStore.AcaoAlarmeBloqueado.APENAS_CANCELAR_ALARME -> {
                        // Preserva eventual registro de publicação ainda não sincronizado com o Dart.
                        try {
                            plataforma.cancelarAlarme(context, id)
                        } catch (_: Throwable) {
                        }
                    }

                    NotificacoesLembretesStore.AcaoAlarmeBloqueado.CANCELAR_E_REMOVER -> {
                        try {
                            plataforma.cancelarAlarme(context, id)
                        } catch (_: Throwable) {
                        }
                        store.removerAgendamento(id)
                    }

                    NotificacoesLembretesStore.AcaoAlarmeBloqueado.RETER -> {
                        // O alarme original pode não existir mais após esta entrega: a
                        // retenção é gravada no registro durável e recuperada pelo Dart
                        // (ou pelo boot) com um alarme novo.
                        store.reterAlarme(id)
                        return ResultadoAlarme.RETIDA
                    }
                }
                return ResultadoAlarme.BLOQUEADA
            }

            garantirCanal(context)
            val desfecho = publicarComIntencao(
                context,
                store,
                NotificacoesLembretesStore.Intencao(
                    id = id,
                    escopoConta = escopo,
                    geracaoSessao = geracao,
                    lembreteId = lembreteId,
                    criterio = "data",
                    estagio = estagio,
                    revisao = revisao,
                    tentativaEmUtcMs = plataforma.agoraMs(),
                ),
            )
            if (desfecho == DesfechoPublicacao.CONFIRMADA) return ResultadoAlarme.PUBLICADA
            return tratarFalhaNoReceiver(context, store, id, tentativa, desfecho)
        }

    /**
     * Falha de publicação/confirmação no receiver: agenda retentativa em 5 min
     * (no máximo 3). O contador viaja no PendingIntent, de modo que o limite vale
     * mesmo se a persistência estiver indisponível. Esgotadas as tentativas o
     * registro (e a intenção) permanecem: nada é marcado como notificado e a
     * pendência fica disponível para recuperação posterior.
     */
    private fun tratarFalhaNoReceiver(
        context: Context,
        store: NotificacoesLembretesStore,
        id: Int,
        tentativa: Int,
        desfecho: DesfechoPublicacao,
    ): ResultadoAlarme {
        val registro = store.listarAgendamentos().firstOrNull { it.id == id }
        if (registro != null && tentativa < MAX_RETENTATIVAS) {
            val proxima = tentativa + 1
            val agendou = try {
                plataforma.agendarRetentativa(
                    context,
                    registro.copy(dispararEmUtcMs = plataforma.agoraMs() + RETENTATIVA_MS),
                    proxima,
                )
            } catch (_: Throwable) {
                false
            }
            if (agendou) {
                store.registrarTentativaFalha(id, proxima, esgotado = false)
                return ResultadoAlarme.NOVA_TENTATIVA_AGENDADA
            }
        }
        store.registrarTentativaFalha(id, tentativa, esgotado = true)
        return ResultadoAlarme.ESGOTADA
    }

    fun limparEmissao(
        context: Context,
        escopoConta: String,
        lembreteId: String,
        estagio: String?,
        revisao: Long? = null,
    ): Boolean = synchronized(NotificacoesLembretesStore.lock) {
        plataforma.criarStore(context).limparEmissao(escopoConta, lembreteId, estagio, revisao)
    }

    // ------------------------------------------------------------------
    // Protocolo de revisão (N1 → D → N2) e recuperação de intenções.
    // ------------------------------------------------------------------

    /** N1: fecha durável e atomicamente a autorização do lembrete. `false` = abortar a edição. */
    fun iniciarTransicao(
        context: Context,
        escopoConta: String,
        lembreteId: String,
        revisaoPendente: Long,
    ): Boolean = synchronized(NotificacoesLembretesStore.lock) {
        plataforma.criarStore(context).iniciarTransicao(escopoConta, lembreteId, revisaoPendente)
    }

    /**
     * N2/rollback: define a revisão autorizada (`revisao > 0`) ou revoga
     * (`revisao <= 0`) e aplica a política aos registros do lembrete: alarmes
     * retidos da revisão vigente são rearmados com um alarme NOVO; registros e
     * intenções de outras revisões são descartados. `false` se algum passo falhou
     * (referências preservadas; repetir é idempotente).
     */
    fun autorizarRevisao(
        context: Context,
        escopoConta: String,
        lembreteId: String,
        revisao: Long,
    ): Boolean = synchronized(NotificacoesLembretesStore.lock) {
        val store = plataforma.criarStore(context)
        if (!store.definirAutorizacao(escopoConta, lembreteId, revisao)) return false
        aplicarAutorizacaoLembrete(context, store, escopoConta, lembreteId, revisao)
    }

    /** O Drift é a fonte de verdade: substitui as autorizações do escopo e aplica a política. */
    fun sincronizarAutorizacoes(
        context: Context,
        escopoConta: String,
        vigentes: Map<String, Long>,
    ): Boolean = synchronized(NotificacoesLembretesStore.lock) {
        val store = plataforma.criarStore(context)
        val lembretes = linkedSetOf<String>()
        lembretes.addAll(vigentes.keys)
        store.listarAgendamentos().filter { it.escopoConta == escopoConta }
            .forEach { lembretes.add(it.lembreteId) }
        store.listarIntencoes().filter { it.escopoConta == escopoConta }
            .forEach { lembretes.add(it.lembreteId) }
        if (!store.sincronizarAutorizacoes(escopoConta, vigentes)) return false
        var ok = true
        for (lembreteId in lembretes) {
            if (!aplicarAutorizacaoLembrete(context, store, escopoConta, lembreteId, vigentes[lembreteId] ?: 0L)) {
                ok = false
            }
        }
        ok
    }

    private fun aplicarAutorizacaoLembrete(
        context: Context,
        store: NotificacoesLembretesStore,
        escopoConta: String,
        lembreteId: String,
        revisaoVigente: Long,
    ): Boolean {
        var ok = true
        for (reg in store.listarAgendamentos()) {
            if (reg.escopoConta != escopoConta || reg.lembreteId != lembreteId) continue
            if (reg.entregueEmUtcMs > 0L) continue
            if (revisaoVigente > 0L && reg.revisao == revisaoVigente) {
                // Sob restauração pendente o rearme é adiado (evita ciclo de alarmes
                // retidos): a liberação/cancelamento rearma uma única vez.
                if ((reg.retido || reg.esgotado) && !store.bloqueioRestauracaoAtivo(escopoConta)) {
                    if (!rearmarAgora(context, store, reg)) ok = false
                }
            } else {
                val cancelou = try {
                    plataforma.cancelarAlarme(context, reg.id)
                    true
                } catch (_: Throwable) {
                    false
                }
                if (!cancelou || !store.removerAgendamento(reg.id)) ok = false
            }
        }
        for (intencao in store.listarIntencoes()) {
            if (intencao.escopoConta != escopoConta || intencao.lembreteId != lembreteId) continue
            if (revisaoVigente > 0L && intencao.revisao == revisaoVigente) continue
            // Intenção de revisão obsoleta: a notificação obsoleta sai da bandeja e
            // NUNCA é republicada.
            val removeu = try {
                plataforma.cancelarNotificacao(context, intencao.id)
                store.removerIntencao(intencao.id)
            } catch (_: Throwable) {
                false
            }
            if (!removeu) ok = false
        }
        return ok
    }

    private fun rearmarAgora(
        context: Context,
        store: NotificacoesLembretesStore,
        reg: NotificacoesLembretesStore.RegistroAgendamento,
    ): Boolean {
        val agendou = try {
            plataforma.agendarAlarme(context, reg.copy(dispararEmUtcMs = plataforma.agoraMs()))
        } catch (_: Throwable) {
            false
        }
        return agendou && store.limparRetencao(reg.id)
    }

    /** Recuperação: rearma (com alarme novo) retidos/esgotados cuja revisão segue vigente. */
    fun retomarPendencias(context: Context): Boolean = synchronized(NotificacoesLembretesStore.lock) {
        retomarPendenciasInterno(context, plataforma.criarStore(context))
    }

    private fun retomarPendenciasInterno(
        context: Context,
        store: NotificacoesLembretesStore,
    ): Boolean {
        if (!store.autorizado || store.limpezaPendente) return false
        if (store.bloqueioRestauracaoAtivo(store.escopoAtivo)) return false
        var ok = true
        for (reg in store.listarAgendamentos()) {
            if (reg.escopoConta != store.escopoAtivo || reg.geracaoSessao != store.geracaoSessao) continue
            if (reg.entregueEmUtcMs > 0L || !(reg.retido || reg.esgotado)) continue
            if (store.emTransicao(reg.escopoConta, reg.lembreteId)) continue
            if (!store.revisaoVigente(reg.escopoConta, reg.lembreteId, reg.revisao)) continue
            if (!rearmarAgora(context, store, reg)) ok = false
        }
        return ok
    }

    // ------------------------------------------------------------------
    // Protocolo de restauração de backup (ver NotificacoesLembretesStore).
    // ------------------------------------------------------------------

    fun iniciarRestauracao(
        context: Context,
        escopoConta: String,
        geracaoSessao: Long,
        token: String,
        geracaoDrift: Long,
    ): String = synchronized(NotificacoesLembretesStore.lock) {
        plataforma.criarStore(context)
            .iniciarRestauracao(escopoConta, geracaoSessao, token, geracaoDrift).codigo
    }

    fun confirmarRestauracao(
        context: Context,
        escopoConta: String,
        geracaoSessao: Long,
        token: String,
    ): String = synchronized(NotificacoesLembretesStore.lock) {
        plataforma.criarStore(context).confirmarRestauracao(escopoConta, geracaoSessao, token).codigo
    }

    /**
     * CONFIRMADA -> PUBLICANDO e, uma única vez, rearma os alarmes retidos cuja
     * revisão vigente já foi preparada (alarmes NOVOS; nunca identidades antigas).
     */
    fun liberarRestauracao(
        context: Context,
        escopoConta: String,
        geracaoSessao: Long,
        token: String,
    ): String = synchronized(NotificacoesLembretesStore.lock) {
        val store = plataforma.criarStore(context)
        val resultado = store.liberarRestauracao(escopoConta, geracaoSessao, token)
        if (resultado == NotificacoesLembretesStore.ResultadoRestauracao.OK) {
            retomarPendenciasInterno(context, store)
        }
        resultado.codigo
    }

    fun finalizarRestauracao(
        context: Context,
        escopoConta: String,
        geracaoSessao: Long,
        token: String,
    ): String = synchronized(NotificacoesLembretesStore.lock) {
        plataforma.criarStore(context).finalizarRestauracao(escopoConta, geracaoSessao, token).codigo
    }

    /** Restauração NÃO confirmada: remove o bloqueio e recupera os alarmes legítimos retidos. */
    fun cancelarRestauracao(
        context: Context,
        escopoConta: String,
        geracaoSessao: Long,
        token: String,
    ): String = synchronized(NotificacoesLembretesStore.lock) {
        val store = plataforma.criarStore(context)
        val resultado = store.cancelarRestauracao(escopoConta, geracaoSessao, token)
        if (resultado == NotificacoesLembretesStore.ResultadoRestauracao.OK) {
            retomarPendenciasInterno(context, store)
        }
        resultado.codigo
    }

    fun obterRestauracao(context: Context, escopoConta: String): Map<String, Any?> =
        synchronized(NotificacoesLembretesStore.lock) {
            val store = plataforma.criarStore(context)
            val (registro, incerto) = store.obterRestauracao(escopoConta)
            mapOf(
                "incerto" to incerto,
                "token" to registro?.token,
                "geracaoDrift" to registro?.geracaoDrift,
                "fase" to registro?.fase,
                "diagnostico" to store.diagnosticarRestauracao(escopoConta).codigo,
            )
        }

    fun ressincronizarRestauracoes(context: Context): Boolean =
        synchronized(NotificacoesLembretesStore.lock) {
            plataforma.criarStore(context).ressincronizarRestauracoes()
        }

    /**
     * Resolve uma intenção pendente (notificação possivelmente exibida sem
     * confirmação durável). REVALIDA sessão, autorização e revisão antes de
     * qualquer republicação; [descartar] força o descarte (o Dart decidiu que o
     * estado do lembrete não comporta o aviso). Retorna `promovida`,
     * `republicada`, `descartada`, `inexistente` ou `falha`.
     *
     * A ausência da notificação em `getActiveNotifications` NÃO prova que ela
     * nunca foi exibida: nesse caso a política é republicar (at-least-once).
     */
    fun resolverIntencao(context: Context, id: Int, descartar: Boolean): String =
        synchronized(NotificacoesLembretesStore.lock) {
            val store = plataforma.criarStore(context)
            val intencao = store.obterIntencao(id) ?: return "inexistente"
            if (store.bloqueioRestauracaoAtivo(intencao.escopoConta)) {
                // Restauração pendente: a intenção é PRESERVADA (nem promovida,
                // nem republicada, nem descartada) até a liberação.
                return "restauracaoPendente"
            }
            val diagnostico = store.diagnosticarExibicao(
                intencao.id,
                intencao.escopoConta,
                intencao.geracaoSessao,
                intencao.lembreteId,
                intencao.estagio,
                intencao.revisao,
            )
            if (diagnostico == NotificacoesLembretesStore.DiagnosticoExibicao.JA_REGISTRADA) {
                // A entrega desta revisão/estágio já está confirmada: intenção redundante.
                return if (store.removerIntencao(id)) "promovida" else "falha"
            }
            if (descartar || diagnostico != NotificacoesLembretesStore.DiagnosticoExibicao.OK) {
                return try {
                    plataforma.cancelarNotificacao(context, id)
                    if (store.removerIntencao(id)) "descartada" else "falha"
                } catch (_: Throwable) {
                    "falha"
                }
            }
            val ativa = try {
                plataforma.notificacaoAtiva(context, id)
            } catch (_: Throwable) {
                false
            }
            if (!ativa) {
                garantirCanal(context)
                val exibiu = try {
                    plataforma.publicarNotificacaoGenerica(context, id)
                } catch (_: Throwable) {
                    false
                }
                if (!exibiu) return "falha"
            }
            val confirmou = store.registrarEntrega(
                id = id,
                escopoConta = intencao.escopoConta,
                geracaoSessaoAtual = intencao.geracaoSessao,
                lembreteId = intencao.lembreteId,
                criterio = intencao.criterio,
                estagio = intencao.estagio,
                entregueEmUtcMs = if (ativa) intencao.tentativaEmUtcMs else plataforma.agoraMs(),
                revisao = intencao.revisao,
            )
            if (!confirmou) "falha" else if (ativa) "promovida" else "republicada"
        }

    fun obterEstadoParaDart(context: Context): Map<String, Any?> =
        synchronized(NotificacoesLembretesStore.lock) {
            plataforma.criarStore(context).obterEstadoParaDart()
        }

    internal fun criarPendingIntentAlarme(
        context: Context,
        registro: NotificacoesLembretesStore.RegistroAgendamento,
        tentativa: Int = 0,
    ): PendingIntent {
        val intent = Intent(context.applicationContext, LembreteAlarmeReceiver::class.java).apply {
            action = ACTION_DISPARAR_LEMBRETE
            putExtra(EXTRA_ID, registro.id)
            putExtra(EXTRA_ESCOPO, registro.escopoConta)
            putExtra(EXTRA_GERACAO, registro.geracaoSessao)
            putExtra(EXTRA_LEMBRETE_ID, registro.lembreteId)
            putExtra(EXTRA_ESTAGIO, registro.estagio)
            putExtra(EXTRA_REVISAO, registro.revisao)
            putExtra(EXTRA_TENTATIVA, tentativa)
        }
        return PendingIntent.getBroadcast(
            context.applicationContext,
            registro.id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }
}
