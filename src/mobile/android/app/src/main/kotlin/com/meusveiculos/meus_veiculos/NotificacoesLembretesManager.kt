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

        fun cancelarAlarme(context: Context, id: Int)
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
        JA_REGISTRADA("jaRegistrada"),
        SEM_PERMISSAO("semPermissao"),
        SESSAO_INVALIDA("sessaoInvalida"),
        FALHA("falha"),
    }

    fun exibirAgora(
        context: Context,
        id: Int,
        escopoConta: String,
        geracaoSessao: Long,
        lembreteId: String,
        estagio: String,
    ): Boolean = exibirAgoraDetalhado(
        context,
        id,
        escopoConta,
        geracaoSessao,
        lembreteId,
        estagio,
    ) == ResultadoExibicao.PUBLICADA

    /**
     * Igual a [exibirAgora], mas distingue o motivo: publicada, emissão já
     * registrada para o estágio, permissão indisponível, sessão inválida ou falha.
     */
    fun exibirAgoraDetalhado(
        context: Context,
        id: Int,
        escopoConta: String,
        geracaoSessao: Long,
        lembreteId: String,
        estagio: String,
    ): ResultadoExibicao = synchronized(NotificacoesLembretesStore.lock) {
        if (id !in 1..NotificacoesLembretesStore.MAX_ID_ANDROID) return ResultadoExibicao.FALHA
        garantirCanal(context)
        val store = plataforma.criarStore(context)
        when (store.diagnosticarExibicao(id, escopoConta, geracaoSessao, lembreteId, estagio)) {
            NotificacoesLembretesStore.DiagnosticoExibicao.OK -> Unit
            NotificacoesLembretesStore.DiagnosticoExibicao.SESSAO_INVALIDA ->
                return ResultadoExibicao.SESSAO_INVALIDA
            NotificacoesLembretesStore.DiagnosticoExibicao.JA_REGISTRADA ->
                return ResultadoExibicao.JA_REGISTRADA
            NotificacoesLembretesStore.DiagnosticoExibicao.FALHA -> return ResultadoExibicao.FALHA
        }
        val exibiu = try {
            plataforma.publicarNotificacaoGenerica(context, id)
        } catch (_: Throwable) {
            false
        }
        if (!exibiu) {
            val semPermissao = try {
                !plataforma.temPermissaoNotificacao(context)
            } catch (_: Throwable) {
                false
            }
            return if (semPermissao) ResultadoExibicao.SEM_PERMISSAO else ResultadoExibicao.FALHA
        }
        store.registrarEntrega(
            id = id,
            escopoConta = escopoConta,
            geracaoSessaoAtual = geracaoSessao,
            lembreteId = lembreteId,
            criterio = "odometro",
            estagio = estagio,
            entregueEmUtcMs = plataforma.agoraMs(),
        )
        return ResultadoExibicao.PUBLICADA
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
        val removeu = store.removerAgendamento(id)
        return removeu && !falhouNotificacao
    }

    fun cancelarTodas(context: Context) = synchronized(NotificacoesLembretesStore.lock) {
        val store = plataforma.criarStore(context)
        val registros = store.listarAgendamentos()
        for (reg in registros) {
            var falhou = false
            try {
                plataforma.cancelarAlarme(context, reg.id)
            } catch (_: Throwable) {
                falhou = true
            }
            if (!falhou) {
                store.removerAgendamento(reg.id)
            }
        }
        plataforma.cancelarTodasNotificacoes(context)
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

    fun processarAlarmeRecebido(context: Context, intent: Intent) =
        synchronized(NotificacoesLembretesStore.lock) {
            val id = intent.getIntExtra(EXTRA_ID, -1)
            val escopo = intent.getStringExtra(EXTRA_ESCOPO) ?: ""
            val geracao = intent.getLongExtra(EXTRA_GERACAO, -1L)
            val lembreteId = intent.getStringExtra(EXTRA_LEMBRETE_ID) ?: ""
            val estagio = intent.getStringExtra(EXTRA_ESTAGIO) ?: ""

            val store = plataforma.criarStore(context)
            if (!store.podeEntregar(id, escopo, geracao, lembreteId, estagio)) {
                when (store.classificarAlarmeBloqueado(id, escopo, geracao, lembreteId, estagio)) {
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
                }
                return
            }

            garantirCanal(context)
            val exibiu = try {
                plataforma.publicarNotificacaoGenerica(context, id)
            } catch (_: Throwable) {
                false
            }
            if (exibiu) {
                store.registrarEntrega(
                    id = id,
                    escopoConta = escopo,
                    geracaoSessaoAtual = geracao,
                    lembreteId = lembreteId,
                    criterio = "data",
                    estagio = estagio,
                    entregueEmUtcMs = plataforma.agoraMs(),
                )
            }
        }

    fun limparEmissao(
        context: Context,
        escopoConta: String,
        lembreteId: String,
        estagio: String?,
    ): Boolean = synchronized(NotificacoesLembretesStore.lock) {
        plataforma.criarStore(context).limparEmissao(escopoConta, lembreteId, estagio)
    }

    fun obterEstadoParaDart(context: Context): Map<String, Any?> =
        synchronized(NotificacoesLembretesStore.lock) {
            plataforma.criarStore(context).obterEstadoParaDart()
        }

    internal fun criarPendingIntentAlarme(
        context: Context,
        registro: NotificacoesLembretesStore.RegistroAgendamento,
    ): PendingIntent {
        val intent = Intent(context.applicationContext, LembreteAlarmeReceiver::class.java).apply {
            action = ACTION_DISPARAR_LEMBRETE
            putExtra(EXTRA_ID, registro.id)
            putExtra(EXTRA_ESCOPO, registro.escopoConta)
            putExtra(EXTRA_GERACAO, registro.geracaoSessao)
            putExtra(EXTRA_LEMBRETE_ID, registro.lembreteId)
            putExtra(EXTRA_ESTAGIO, registro.estagio)
        }
        return PendingIntent.getBroadcast(
            context.applicationContext,
            registro.id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }
}
