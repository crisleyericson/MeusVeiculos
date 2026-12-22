package com.meusveiculos.meus_veiculos

import android.Manifest
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import java.util.TimeZone
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class NotificacoesLembretesNativeTest {

    private lateinit var context: Context
    private lateinit var alarmManager: AlarmManager
    private lateinit var notificationManager: NotificationManager

    @Before
    fun setUp() {
        val app = RuntimeEnvironment.getApplication()
        shadowOf(app).grantPermissions(Manifest.permission.POST_NOTIFICATIONS)
        context = app
        alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        notificationManager =
            context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        NotificacoesLembretesManager.restaurarPlataformaPadrao()
        NotificacoesLembretesStore.resetarEstadoMemoriaParaTeste()
        context.getSharedPreferences("meusveiculos_notif_auth", Context.MODE_PRIVATE)
            .edit()
            .clear()
            .commit()
    }

    @After
    fun tearDown() {
        NotificacoesLembretesManager.restaurarPlataformaPadrao()
        NotificacoesLembretesStore.resetarEstadoMemoriaParaTeste()
    }

    /**
     * Proxy de SharedPreferences que permite injetar falhas determinísticas de
     * `commit() == false` sem alterar a lógica real de [NotificacoesLembretesStore].
     */
    private class SharedPreferencesComFalha(
        private val delegate: SharedPreferences,
        var falharCommit: Boolean = false,
    ) : SharedPreferences by delegate {
        override fun edit(): SharedPreferences.Editor {
            val inner = delegate.edit()
            return object : SharedPreferences.Editor {
                override fun putString(key: String?, value: String?) = apply { inner.putString(key, value) }
                override fun putStringSet(key: String?, values: MutableSet<String>?) =
                    apply { inner.putStringSet(key, values) }
                override fun putInt(key: String?, value: Int) = apply { inner.putInt(key, value) }
                override fun putLong(key: String?, value: Long) = apply { inner.putLong(key, value) }
                override fun putFloat(key: String?, value: Float) = apply { inner.putFloat(key, value) }
                override fun putBoolean(key: String?, value: Boolean) = apply { inner.putBoolean(key, value) }
                override fun remove(key: String?) = apply { inner.remove(key) }
                override fun clear() = apply { inner.clear() }
                override fun commit(): Boolean = if (falharCommit) false else inner.commit()
                override fun apply() {
                    if (!falharCommit) inner.apply()
                }
            }
        }
    }

    /**
     * Delega tudo à plataforma real do Android (Robolectric), permitindo
     * injetar falhas específicas ou hooks de concorrência em pontos controlados.
     */
    private open class PlataformaInstrumentada(
        private val base: NotificacoesLembretesManager.Plataforma,
        private val prefsOverride: SharedPreferences? = null,
    ) : NotificacoesLembretesManager.Plataforma {
        var falharAgendarAlarme = false
        var falharCancelarAlarme = false
        var falharCancelarTodas = false
        var cancelamentosAlarmeChamados = mutableListOf<Int>()
        var publicacoesChamadas = AtomicInteger(0)
        var aoPublicar: (() -> Unit)? = null
        var fusoOverride: TimeZone? = null
        var agoraOverrideMs: Long? = null

        override fun criarStore(context: Context): NotificacoesLembretesStore =
            if (prefsOverride != null) NotificacoesLembretesStore(prefsOverride)
            else base.criarStore(context)

        override fun temPermissaoNotificacao(context: Context): Boolean = true

        override fun agendarAlarme(
            context: Context,
            registro: NotificacoesLembretesStore.RegistroAgendamento,
        ): Boolean {
            if (falharAgendarAlarme) throw SecurityException("falha simulada no AlarmManager")
            return base.agendarAlarme(context, registro)
        }

        override fun cancelarAlarme(context: Context, id: Int) {
            cancelamentosAlarmeChamados.add(id)
            if (falharCancelarAlarme) throw IllegalStateException("falha simulada ao cancelar alarme")
            base.cancelarAlarme(context, id)
        }

        override fun publicarNotificacaoGenerica(context: Context, id: Int): Boolean {
            aoPublicar?.invoke()
            publicacoesChamadas.incrementAndGet()
            return base.publicarNotificacaoGenerica(context, id)
        }

        override fun cancelarNotificacao(context: Context, id: Int) {
            base.cancelarNotificacao(context, id)
        }

        override fun cancelarTodasNotificacoes(context: Context) {
            if (falharCancelarTodas) throw IllegalStateException("falha simulada em cancelAll")
            base.cancelarTodasNotificacoes(context)
        }

        override fun agoraMs(): Long = agoraOverrideMs ?: base.agoraMs()

        override fun fusoAtual(): TimeZone = fusoOverride ?: base.fusoAtual()
    }

    @Test
    fun falhaDeCommitNaInvalidacaoMantemFailClosedENaoReportaLimpo() {
        val prefsReais =
            context.getSharedPreferences("meusveiculos_notif_auth", Context.MODE_PRIVATE)
        val prefsFalha = SharedPreferencesComFalha(prefsReais)
        val plat = PlataformaInstrumentada(NotificacoesLembretesManager.plataforma, prefsFalha)
        NotificacoesLembretesManager.plataforma = plat

        val geracao = NotificacoesLembretesManager.ativarSessao(context, "contaA")
        assertTrue(geracao > 0L)
        assertTrue(
            NotificacoesLembretesManager.agendar(
                context = context,
                id = 10,
                escopoConta = "contaA",
                geracaoSessao = geracao,
                lembreteId = "lem-1",
                estagio = "proximo",
                dispararEmUtcMs = System.currentTimeMillis() + 60_000L,
                fusoIana = "America/Sao_Paulo",
                dataAno = 2027,
                dataMes = 5,
                dataDia = 10,
                horaMinutos = 480,
            ),
        )

        // Simula falha total de commit() no SharedPreferences durante logout.
        prefsFalha.falharCommit = true
        val resp = NotificacoesLembretesManager.invalidarSessaoELimpar(context, "contaA", null)
        assertEquals("falhaPendente", resp["resultado"])

        val store = NotificacoesLembretesStore(prefsFalha)
        // Fail-closed: mesmo sem commit em disco, autorização fica bloqueada.
        assertFalse(store.autorizado)
        assertTrue(store.limpezaPendente)

        // Alarme atrasado não pode publicar notificação.
        val intentAlarme = Intent(context, LembreteAlarmeReceiver::class.java).apply {
            action = NotificacoesLembretesManager.ACTION_DISPARAR_LEMBRETE
            putExtra(NotificacoesLembretesManager.EXTRA_ID, 10)
            putExtra(NotificacoesLembretesManager.EXTRA_ESCOPO, "contaA")
            putExtra(NotificacoesLembretesManager.EXTRA_GERACAO, geracao)
            putExtra(NotificacoesLembretesManager.EXTRA_LEMBRETE_ID, "lem-1")
            putExtra(NotificacoesLembretesManager.EXTRA_ESTAGIO, "proximo")
        }
        LembreteAlarmeReceiver().onReceive(context, intentAlarme)
        assertEquals(0, plat.publicacoesChamadas.get())

        // Nova ativação também falha fechado enquanto commit() não se recupera.
        assertEquals(-1L, NotificacoesLembretesManager.ativarSessao(context, "contaB"))

        // Boot não reagenda enquanto estado estiver incerto.
        LembreteBootReceiver().onReceive(context, Intent(Intent.ACTION_BOOT_COMPLETED))
        assertEquals(0, shadowOf(alarmManager).scheduledAlarms.size)

        // Quando persistência volta a funcionar, recuperação conclui limpeza e libera nova sessão.
        prefsFalha.falharCommit = false
        assertTrue(NotificacoesLembretesManager.recuperarLimpezaPendente(context))
        assertFalse(store.limpezaPendente)
        val novaGeracao = NotificacoesLembretesManager.ativarSessao(context, "contaB")
        assertTrue(novaGeracao > geracao)
    }

    @Test
    fun falhaDeCancelamentoDeAlarmeMantemLimpezaPendenteMesmoComCancelAllOkERecupera() {
        val plat = PlataformaInstrumentada(NotificacoesLembretesManager.plataforma)
        NotificacoesLembretesManager.plataforma = plat

        val geracao = NotificacoesLembretesManager.ativarSessao(context, "contaA")
        assertTrue(
            NotificacoesLembretesManager.agendar(
                context = context,
                id = 21,
                escopoConta = "contaA",
                geracaoSessao = geracao,
                lembreteId = "lem-21",
                estagio = "vencido",
                dispararEmUtcMs = System.currentTimeMillis() + 120_000L,
                fusoIana = "America/Sao_Paulo",
                dataAno = 2027,
                dataMes = 6,
                dataDia = 15,
                horaMinutos = 480,
            ),
        )

        // Apenas cancelarAlarme falha; NotificationManager.cancelAll funciona.
        plat.falharCancelarAlarme = true
        val resp = NotificacoesLembretesManager.invalidarSessaoELimpar(context, "contaA", null)
        assertEquals("falhaPendente", resp["resultado"])

        val store = NotificacoesLembretesStore(context)
        assertFalse(store.autorizado)
        assertTrue(store.limpezaPendente)
        assertEquals(listOf(21), store.obterIdsPendentesLimpeza())

        // Recuperação enquanto cancelarAlarme ainda falha mantém pendência.
        assertFalse(NotificacoesLembretesManager.recuperarLimpezaPendente(context))
        assertTrue(store.limpezaPendente)

        // Quando AlarmManager volta a responder, recuperação conclui limpeza.
        plat.falharCancelarAlarme = false
        assertTrue(NotificacoesLembretesManager.recuperarLimpezaPendente(context))
        assertFalse(store.limpezaPendente)
        assertTrue(store.obterIdsPendentesLimpeza().isEmpty())
    }

    @Test
    fun falhaAoAgendarNoAlarmManagerFazRollbackNoStore() {
        val plat = PlataformaInstrumentada(NotificacoesLembretesManager.plataforma)
        NotificacoesLembretesManager.plataforma = plat

        val geracao = NotificacoesLembretesManager.ativarSessao(context, "contaA")
        plat.falharAgendarAlarme = true
        val agendou = NotificacoesLembretesManager.agendar(
            context = context,
            id = 33,
            escopoConta = "contaA",
            geracaoSessao = geracao,
            lembreteId = "lem-33",
            estagio = "proximo",
            dispararEmUtcMs = System.currentTimeMillis() + 60_000L,
            fusoIana = "America/Sao_Paulo",
            dataAno = 2027,
            dataMes = 7,
            dataDia = 1,
            horaMinutos = 480,
        )
        assertFalse(agendou)
        assertTrue(NotificacoesLembretesStore(context).listarAgendamentos().isEmpty())
    }

    @Test
    fun alarmeObsoletoNaoCancelaNemRemoveAgendamentoValidoDaNovaSessao() {
        val plat = PlataformaInstrumentada(NotificacoesLembretesManager.plataforma)
        NotificacoesLembretesManager.plataforma = plat

        // Conta A agenda com ID 42 na geração 1.
        val g1 = NotificacoesLembretesManager.ativarSessao(context, "contaA")
        assertTrue(
            NotificacoesLembretesManager.agendar(
                context = context,
                id = 42,
                escopoConta = "contaA",
                geracaoSessao = g1,
                lembreteId = "lem-A",
                estagio = "proximo",
                dispararEmUtcMs = System.currentTimeMillis() + 60_000L,
                fusoIana = "America/Sao_Paulo",
                dataAno = 2027,
                dataMes = 8,
                dataDia = 1,
                horaMinutos = 480,
            ),
        )

        // Sessão A é encerrada e Conta B reutiliza o mesmo ID 42 na geração 3.
        NotificacoesLembretesManager.invalidarSessaoELimpar(context, "contaA", null)
        val g2 = NotificacoesLembretesManager.ativarSessao(context, "contaB")
        assertTrue(g2 > g1)
        assertTrue(
            NotificacoesLembretesManager.agendar(
                context = context,
                id = 42,
                escopoConta = "contaB",
                geracaoSessao = g2,
                lembreteId = "lem-B",
                estagio = "vencido",
                dispararEmUtcMs = System.currentTimeMillis() + 300_000L,
                fusoIana = "America/Sao_Paulo",
                dataAno = 2027,
                dataMes = 9,
                dataDia = 1,
                horaMinutos = 480,
            ),
        )
        plat.cancelamentosAlarmeChamados.clear()
        assertEquals(1, shadowOf(alarmManager).scheduledAlarms.size)

        // Dispara um Intent obsoleto da Conta A (geração g1, id 42).
        val intentObsoleto = Intent(context, LembreteAlarmeReceiver::class.java).apply {
            action = NotificacoesLembretesManager.ACTION_DISPARAR_LEMBRETE
            putExtra(NotificacoesLembretesManager.EXTRA_ID, 42)
            putExtra(NotificacoesLembretesManager.EXTRA_ESCOPO, "contaA")
            putExtra(NotificacoesLembretesManager.EXTRA_GERACAO, g1)
            putExtra(NotificacoesLembretesManager.EXTRA_LEMBRETE_ID, "lem-A")
            putExtra(NotificacoesLembretesManager.EXTRA_ESTAGIO, "proximo")
        }
        LembreteAlarmeReceiver().onReceive(context, intentObsoleto)

        // Não pode publicar, nem cancelar o alarme da Conta B, nem remover do store!
        assertEquals(0, plat.publicacoesChamadas.get())
        assertTrue(plat.cancelamentosAlarmeChamados.isEmpty())
        assertEquals(1, shadowOf(alarmManager).scheduledAlarms.size)
        val registros = NotificacoesLembretesStore(context).listarAgendamentos()
        assertEquals(1, registros.size)
        assertEquals("contaB", registros.single().escopoConta)
        assertEquals(g2, registros.single().geracaoSessao)
        assertEquals("lem-B", registros.single().lembreteId)
    }

    @Test
    fun alarmeDuplicadoAposPublicacaoPreservaRegistroNaoSincronizadoComDart() {
        val plat = PlataformaInstrumentada(NotificacoesLembretesManager.plataforma)
        NotificacoesLembretesManager.plataforma = plat

        val geracao = NotificacoesLembretesManager.ativarSessao(context, "contaA")
        assertTrue(
            NotificacoesLembretesManager.agendar(
                context = context,
                id = 7,
                escopoConta = "contaA",
                geracaoSessao = geracao,
                lembreteId = "lem-7",
                estagio = "proximo",
                dispararEmUtcMs = System.currentTimeMillis() + 60_000L,
                fusoIana = "America/Sao_Paulo",
                dataAno = 2027,
                dataMes = 5,
                dataDia = 1,
                horaMinutos = 480,
            ),
        )

        val intent = Intent(context, LembreteAlarmeReceiver::class.java).apply {
            action = NotificacoesLembretesManager.ACTION_DISPARAR_LEMBRETE
            putExtra(NotificacoesLembretesManager.EXTRA_ID, 7)
            putExtra(NotificacoesLembretesManager.EXTRA_ESCOPO, "contaA")
            putExtra(NotificacoesLembretesManager.EXTRA_GERACAO, geracao)
            putExtra(NotificacoesLembretesManager.EXTRA_LEMBRETE_ID, "lem-7")
            putExtra(NotificacoesLembretesManager.EXTRA_ESTAGIO, "proximo")
        }

        // Primeiro disparo publica notificação estritamente genérica e grava entrega.
        LembreteAlarmeReceiver().onReceive(context, intent)
        assertEquals(1, plat.publicacoesChamadas.get())
        val notificacoes = shadowOf(notificationManager).allNotifications
        assertEquals(1, notificacoes.size)
        assertEquals(
            NotificacoesLembretesManager.TITULO_GENERICO,
            notificacoes.single().extras.getCharSequence(Notification.EXTRA_TITLE),
        )
        assertEquals(
            NotificacoesLembretesManager.CORPO_GENERICO,
            notificacoes.single().extras.getCharSequence(Notification.EXTRA_TEXT),
        )

        // Segundo disparo duplicado é bloqueado, mas PRESERVA o registro de publicação
        // para que obterEstadoParaDart() sincronize com o SQLite.
        LembreteAlarmeReceiver().onReceive(context, intent)
        assertEquals(1, plat.publicacoesChamadas.get())
        val estado = NotificacoesLembretesManager.obterEstadoParaDart(context)
        @Suppress("UNCHECKED_CAST")
        val entregas = estado["entregasConfirmadas"] as List<Map<String, Any?>>
        assertEquals(1, entregas.size)
        assertEquals(7, entregas.single()["id"])
        assertEquals("lem-7", entregas.single()["lembreteId"])
    }

    @Test
    fun concorrenciaEntreAlarmeReceiverEInvalidacaoRespeitaLockCompartilhado() {
        val plat = PlataformaInstrumentada(NotificacoesLembretesManager.plataforma)
        NotificacoesLembretesManager.plataforma = plat

        val geracao = NotificacoesLembretesManager.ativarSessao(context, "contaA")
        assertTrue(
            NotificacoesLembretesManager.agendar(
                context = context,
                id = 55,
                escopoConta = "contaA",
                geracaoSessao = geracao,
                lembreteId = "lem-55",
                estagio = "vencido",
                dispararEmUtcMs = System.currentTimeMillis() + 60_000L,
                fusoIana = "America/Sao_Paulo",
                dataAno = 2027,
                dataMes = 5,
                dataDia = 20,
                horaMinutos = 480,
            ),
        )

        val entrouPublicacao = CountDownLatch(1)
        val invalidacaoIniciou = CountDownLatch(1)
        val invalidacaoConcluiuAntesDoLock = AtomicBoolean(false)

        plat.aoPublicar = {
            entrouPublicacao.countDown()
            // Aguarda brevemente para garantir que a thread de invalidação tente
            // adquirir o lock enquanto processarAlarmeRecebido está no meio.
            invalidacaoIniciou.await(500, TimeUnit.MILLISECONDS)
            Thread.sleep(60)
        }

        val intent = Intent(context, LembreteAlarmeReceiver::class.java).apply {
            action = NotificacoesLembretesManager.ACTION_DISPARAR_LEMBRETE
            putExtra(NotificacoesLembretesManager.EXTRA_ID, 55)
            putExtra(NotificacoesLembretesManager.EXTRA_ESCOPO, "contaA")
            putExtra(NotificacoesLembretesManager.EXTRA_GERACAO, geracao)
            putExtra(NotificacoesLembretesManager.EXTRA_LEMBRETE_ID, "lem-55")
            putExtra(NotificacoesLembretesManager.EXTRA_ESTAGIO, "vencido")
        }

        val tAlarme = Thread { LembreteAlarmeReceiver().onReceive(context, intent) }
        val tLogout = Thread {
            assertTrue(entrouPublicacao.await(2, TimeUnit.SECONDS))
            invalidacaoIniciou.countDown()
            NotificacoesLembretesManager.invalidarSessaoELimpar(context, "contaA", null)
            invalidacaoConcluiuAntesDoLock.set(true)
        }

        tAlarme.start()
        tLogout.start()
        tAlarme.join(5_000)
        tLogout.join(5_000)

        assertTrue(invalidacaoConcluiuAntesDoLock.get())
        // Após ambas as threads concluírem, a sessão está revogada e o store
        // NÃO contém registros regravados da sessão encerrada.
        val store = NotificacoesLembretesStore(context)
        assertFalse(store.autorizado)
        assertTrue(store.listarAgendamentos().isEmpty())
        assertTrue(shadowOf(notificationManager).allNotifications.isEmpty())
    }

    @Test
    fun bootComSessaoAtivaPreservaEReagendaEBootAposLogoutBloqueia() {
        val plat = PlataformaInstrumentada(NotificacoesLembretesManager.plataforma)
        plat.fusoOverride = TimeZone.getTimeZone("America/Sao_Paulo")
        NotificacoesLembretesManager.plataforma = plat

        val geracao = NotificacoesLembretesManager.ativarSessao(context, "contaA")
        assertTrue(
            NotificacoesLembretesManager.agendar(
                context = context,
                id = 81,
                escopoConta = "contaA",
                geracaoSessao = geracao,
                lembreteId = "lem-boot",
                estagio = "proximo",
                dispararEmUtcMs = System.currentTimeMillis() + 86_400_000L,
                fusoIana = "America/Sao_Paulo",
                dataAno = 2027,
                dataMes = 10,
                dataDia = 1,
                horaMinutos = 480,
            ),
        )

        // Simula reboot limpando os alarmes do AlarmManager (comportamento real do Android).
        for (alarme in shadowOf(alarmManager).scheduledAlarms.toList()) {
            alarme.operation?.let { alarmManager.cancel(it) }
        }
        assertEquals(0, shadowOf(alarmManager).scheduledAlarms.size)

        // Boot com sessão ativa + mudança de fuso reagenda no AlarmManager com novo fuso.
        plat.fusoOverride = TimeZone.getTimeZone("America/Manaus")
        LembreteBootReceiver().onReceive(context, Intent(Intent.ACTION_BOOT_COMPLETED))
        assertEquals(1, shadowOf(alarmManager).scheduledAlarms.size)
        val regPosBoot = NotificacoesLembretesStore(context).listarAgendamentos().single()
        assertEquals("America/Manaus", regPosBoot.fusoIana)
        assertNotNull(regPosBoot)

        // Agora faz logout e simula novo reboot: nenhum alarme pode ser reagendado.
        val resLogout = NotificacoesLembretesManager.invalidarSessaoELimpar(context, "contaA", null)
        assertEquals("limpo", resLogout["resultado"])
        for (alarme in shadowOf(alarmManager).scheduledAlarms.toList()) {
            alarme.operation?.let { alarmManager.cancel(it) }
        }

        LembreteBootReceiver().onReceive(context, Intent(Intent.ACTION_BOOT_COMPLETED))
        assertEquals(0, shadowOf(alarmManager).scheduledAlarms.size)
        assertFalse(NotificacoesLembretesStore(context).autorizado)
    }
}
