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
 * - Valida a autorização persistente (conta ativa, geração de sessão e
 *   validade do lembrete) antes de agendar, exibir ou reagendar no boot.
 */
object NotificacoesLembretesManager {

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

    fun temPermissaoNotificacao(context: Context): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val concedida = ContextCompat.checkSelfPermission(
                context,
                Manifest.permission.POST_NOTIFICATIONS,
            ) == PackageManager.PERMISSION_GRANTED
            if (!concedida) return false
        }
        return NotificationManagerCompat.from(context).areNotificationsEnabled()
    }

    fun ativarSessao(context: Context, escopoConta: String): Long {
        garantirCanal(context)
        val store = NotificacoesLembretesStore(context)
        if (store.limpezaPendente) {
            recuperarLimpezaPendente(context)
        }
        return store.ativarSessao(escopoConta)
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
    ): Boolean {
        if (id !in 1..NotificacoesLembretesStore.MAX_ID_ANDROID) return false
        garantirCanal(context)
        val store = NotificacoesLembretesStore(context)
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
        return agendarNoAlarmManager(context, registro)
    }

    fun exibirAgora(
        context: Context,
        id: Int,
        escopoConta: String,
        geracaoSessao: Long,
        lembreteId: String,
        estagio: String,
    ): Boolean {
        if (id !in 1..NotificacoesLembretesStore.MAX_ID_ANDROID) return false
        garantirCanal(context)
        val store = NotificacoesLembretesStore(context)
        if (!store.podeExibirImediatamente(id, escopoConta, geracaoSessao, lembreteId, estagio)) {
            return false
        }
        val exibiu = publicarNotificacaoGenerica(context, id)
        if (exibiu) {
            store.registrarEntrega(
                id = id,
                escopoConta = escopoConta,
                geracaoSessaoAtual = geracaoSessao,
                lembreteId = lembreteId,
                criterio = "odometro",
                estagio = estagio,
                entregueEmUtcMs = System.currentTimeMillis(),
            )
        }
        return exibiu
    }

    fun cancelar(context: Context, id: Int) {
        if (id !in 1..NotificacoesLembretesStore.MAX_ID_ANDROID) return
        cancelarAlarme(context, id)
        try {
            NotificationManagerCompat.from(context).cancel(id)
        } catch (_: Throwable) {
            // Melhor esforço; store ainda é atualizado pelo chamador/limpeza.
        }
        NotificacoesLembretesStore(context).removerAgendamento(id)
    }

    fun cancelarTodas(context: Context) {
        val store = NotificacoesLembretesStore(context)
        for (reg in store.listarAgendamentos()) {
            cancelarAlarme(context, reg.id)
        }
        NotificationManagerCompat.from(context).cancelAll()
        for (reg in store.listarAgendamentos()) {
            store.removerAgendamento(reg.id)
        }
    }

    /**
     * Invalida a autorização persistente imediatamente (commit síncrono) e
     * tenta cancelar alarmes e notificações da sessão encerrada.
     *
     * Retorna: "limpo", "limpoPorFallback" ou "falhaPendente".
     */
    fun invalidarSessaoELimpar(
        context: Context,
        escopoAnterior: String?,
        proximoEscopo: String?,
    ): Map<String, Any> {
        val store = NotificacoesLembretesStore(context)
        // Passo 1 (crítico): revoga autorização em disco ANTES de chamar APIs externas.
        val invalidacao = store.invalidarSessao(escopoAnterior, proximoEscopo)

        var houveFalhaIndividual = false
        for (id in invalidacao.idsParaCancelar) {
            try {
                cancelarAlarme(context, id)
                NotificationManagerCompat.from(context).cancel(id)
            } catch (_: Throwable) {
                houveFalhaIndividual = true
            }
        }
        // Também garante cancelamento de notificações já exibidas na bandeja.
        if (!houveFalhaIndividual) {
            try {
                NotificationManagerCompat.from(context).cancelAll()
                store.marcarLimpezaConcluida()
                return mapOf(
                    "resultado" to "limpo",
                    "geracaoSessao" to invalidacao.novaGeracao,
                )
            } catch (_: Throwable) {
                houveFalhaIndividual = true
            }
        }

        // Fallback seguro: cancela todas na bandeja.
        return try {
            NotificationManagerCompat.from(context).cancelAll()
            store.marcarLimpezaConcluida()
            mapOf(
                "resultado" to "limpoPorFallback",
                "geracaoSessao" to invalidacao.novaGeracao,
            )
        } catch (_: Throwable) {
            // Mantém limpezaPendente = true em disco para recuperação posterior.
            mapOf(
                "resultado" to "falhaPendente",
                "geracaoSessao" to invalidacao.novaGeracao,
            )
        }
    }

    fun recuperarLimpezaPendente(context: Context): Boolean {
        val store = NotificacoesLembretesStore(context)
        if (!store.limpezaPendente) return true
        return try {
            for (id in store.obterIdsPendentesLimpeza()) {
                cancelarAlarme(context, id)
            }
            NotificationManagerCompat.from(context).cancelAll()
            store.marcarLimpezaConcluida()
            true
        } catch (_: Throwable) {
            false
        }
    }

    /**
     * Chamado pelo LembreteBootReceiver após BOOT_COMPLETED, MY_PACKAGE_REPLACED,
     * TIMEZONE_CHANGED ou TIME_SET.
     *
     * Nunca reagenda notificações de sessões encerradas ou com limpeza pendente.
     */
    fun reagendarAposBootOuTempo(context: Context) {
        val store = NotificacoesLembretesStore(context)
        if (store.limpezaPendente) {
            recuperarLimpezaPendente(context)
        }
        if (!store.autorizado || store.limpezaPendente) {
            // Sessão encerrada: garante remoção de qualquer agendamento residual.
            for (reg in store.listarAgendamentos()) {
                cancelarAlarme(context, reg.id)
                store.removerAgendamento(reg.id)
            }
            return
        }

        garantirCanal(context)
        val escopoAtual = store.escopoAtivo
        val geracaoAtual = store.geracaoSessao
        val fusoAtual = TimeZone.getDefault()
        val agoraMs = System.currentTimeMillis()

        for (reg in store.listarAgendamentos()) {
            if (reg.escopoConta != escopoAtual || reg.geracaoSessao != geracaoAtual) {
                cancelarAlarme(context, reg.id)
                store.removerAgendamento(reg.id)
                continue
            }
            if (reg.criterio != "data" || reg.entregueEmUtcMs > 0L) {
                continue
            }
            val disparoRecalculadoMs = if (reg.dataAno > 0 && reg.dataMes in 1..12 && reg.dataDia in 1..31) {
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
            agendarNoAlarmManager(context, alvo)
        }
    }

    fun processarAlarmeRecebido(context: Context, intent: Intent) {
        val id = intent.getIntExtra(EXTRA_ID, -1)
        val escopo = intent.getStringExtra(EXTRA_ESCOPO) ?: ""
        val geracao = intent.getLongExtra(EXTRA_GERACAO, -1L)
        val lembreteId = intent.getStringExtra(EXTRA_LEMBRETE_ID) ?: ""
        val estagio = intent.getStringExtra(EXTRA_ESTAGIO) ?: ""

        val store = NotificacoesLembretesStore(context)
        if (!store.podeEntregar(id, escopo, geracao, lembreteId, estagio)) {
            if (id in 1..NotificacoesLembretesStore.MAX_ID_ANDROID) {
                cancelarAlarme(context, id)
                store.removerAgendamento(id)
            }
            return
        }

        garantirCanal(context)
        val exibiu = publicarNotificacaoGenerica(context, id)
        if (exibiu) {
            store.registrarEntrega(
                id = id,
                escopoConta = escopo,
                geracaoSessaoAtual = geracao,
                lembreteId = lembreteId,
                criterio = "data",
                estagio = estagio,
                entregueEmUtcMs = System.currentTimeMillis(),
            )
        }
    }

    private fun agendarNoAlarmManager(
        context: Context,
        registro: NotificacoesLembretesStore.RegistroAgendamento,
    ): Boolean {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
            ?: return false
        val pi = criarPendingIntentAlarme(context, registro)
        // Agendamento inexato permitido em Doze, sem SCHEDULE_EXACT_ALARM.
        alarmManager.setAndAllowWhileIdle(
            AlarmManager.RTC_WAKEUP,
            registro.dispararEmUtcMs,
            pi,
        )
        return true
    }

    private fun cancelarAlarme(context: Context, id: Int) {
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

    private fun criarPendingIntentAlarme(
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

    private fun publicarNotificacaoGenerica(context: Context, id: Int): Boolean {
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
}
