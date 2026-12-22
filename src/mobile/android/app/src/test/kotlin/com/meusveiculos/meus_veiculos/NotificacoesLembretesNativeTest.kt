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
import java.util.concurrent.CopyOnWriteArrayList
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

    /** Autoriza a revisão do lembrete no espelho nativo (equivale ao N2 do protocolo). */
    private fun autorizar(escopo: String, lembreteId: String, revisao: Long = 1L): Boolean =
        NotificacoesLembretesManager.autorizarRevisao(context, escopo, lembreteId, revisao)

    private fun agendarT(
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
        revisao: Long = 1L,
    ): Boolean {
        autorizar(escopoConta, lembreteId, revisao)
        return NotificacoesLembretesManager.agendar(
            context = context,
            id = id,
            escopoConta = escopoConta,
            geracaoSessao = geracaoSessao,
            lembreteId = lembreteId,
            estagio = estagio,
            dispararEmUtcMs = dispararEmUtcMs,
            fusoIana = fusoIana,
            dataAno = dataAno,
            dataMes = dataMes,
            dataDia = dataDia,
            horaMinutos = horaMinutos,
            revisao = revisao,
        )
    }

    private fun exibirAgoraDetalhadoT(
        context: Context,
        id: Int,
        escopoConta: String,
        geracaoSessao: Long,
        lembreteId: String,
        estagio: String,
        revisao: Long = 1L,
    ): NotificacoesLembretesManager.ResultadoExibicao {
        autorizar(escopoConta, lembreteId, revisao)
        return NotificacoesLembretesManager.exibirAgoraDetalhado(
            context, id, escopoConta, geracaoSessao, lembreteId, estagio, revisao,
        )
    }

    private fun exibirAgoraT(
        context: Context,
        id: Int,
        escopoConta: String,
        geracaoSessao: Long,
        lembreteId: String,
        estagio: String,
        revisao: Long = 1L,
    ): Boolean = exibirAgoraDetalhadoT(
        context, id, escopoConta, geracaoSessao, lembreteId, estagio, revisao,
    ) == NotificacoesLembretesManager.ResultadoExibicao.PUBLICADA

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
        var aoComitar: ((Map<String, Any?>) -> Unit)? = null,
    ) : SharedPreferences by delegate {
        override fun edit(): SharedPreferences.Editor {
            val inner = delegate.edit()
            val alteracoes = linkedMapOf<String, Any?>()
            return object : SharedPreferences.Editor {
                override fun putString(key: String?, value: String?) = apply {
                    if (key != null) alteracoes[key] = value
                    inner.putString(key, value)
                }

                override fun putStringSet(key: String?, values: MutableSet<String>?) = apply {
                    if (key != null) alteracoes[key] = values
                    inner.putStringSet(key, values)
                }

                override fun putInt(key: String?, value: Int) = apply {
                    if (key != null) alteracoes[key] = value
                    inner.putInt(key, value)
                }

                override fun putLong(key: String?, value: Long) = apply {
                    if (key != null) alteracoes[key] = value
                    inner.putLong(key, value)
                }

                override fun putFloat(key: String?, value: Float) = apply {
                    if (key != null) alteracoes[key] = value
                    inner.putFloat(key, value)
                }

                override fun putBoolean(key: String?, value: Boolean) = apply {
                    if (key != null) alteracoes[key] = value
                    inner.putBoolean(key, value)
                }

                override fun remove(key: String?) = apply {
                    if (key != null) alteracoes.remove(key)
                    inner.remove(key)
                }

                override fun clear() = apply {
                    alteracoes.clear()
                    inner.clear()
                }

                override fun commit(): Boolean {
                    if (falharCommit) return false
                    val ok = inner.commit()
                    if (ok) aoComitar?.invoke(alteracoes.toMap())
                    return ok
                }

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

        var falharAgendarRetentativa = false
        var retentativasAgendadas = mutableListOf<Pair<Int, Int>>()
        var notificacaoAtivaOverride: Boolean? = null
        var falharPublicar = false

        override fun agendarRetentativa(
            context: Context,
            registro: NotificacoesLembretesStore.RegistroAgendamento,
            tentativa: Int,
        ): Boolean {
            if (falharAgendarRetentativa) throw SecurityException("falha simulada na retentativa")
            retentativasAgendadas.add(registro.id to tentativa)
            return base.agendarRetentativa(context, registro, tentativa)
        }

        override fun notificacaoAtiva(context: Context, id: Int): Boolean =
            notificacaoAtivaOverride ?: base.notificacaoAtiva(context, id)

        override fun cancelarAlarme(context: Context, id: Int) {
            cancelamentosAlarmeChamados.add(id)
            if (falharCancelarAlarme) throw IllegalStateException("falha simulada ao cancelar alarme")
            base.cancelarAlarme(context, id)
        }

        override fun publicarNotificacaoGenerica(context: Context, id: Int): Boolean {
            aoPublicar?.invoke()
            publicacoesChamadas.incrementAndGet()
            if (falharPublicar) return false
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
            agendarT(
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
            putExtra(NotificacoesLembretesManager.EXTRA_REVISAO, 1L)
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
            agendarT(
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
        val agendou = agendarT(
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
            agendarT(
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
            agendarT(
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
            putExtra(NotificacoesLembretesManager.EXTRA_REVISAO, 1L)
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
            agendarT(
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
            putExtra(NotificacoesLembretesManager.EXTRA_REVISAO, 1L)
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
        val eventos = CopyOnWriteArrayList<String>()
        val prefsReais =
            context.getSharedPreferences("meusveiculos_notif_auth", Context.MODE_PRIVATE)
        val entregaPersistida = CountDownLatch(1)
        val prefsObs = SharedPreferencesComFalha(prefsReais) { alteracoes ->
            if (alteracoes.containsKey("emissoes_json") && alteracoes["autorizado"] == null) {
                eventos.add("entrega:registrada")
                entregaPersistida.countDown()
            } else if (alteracoes["autorizado"] == false) {
                eventos.add("invalidacao:persistida")
            }
        }
        val plat = PlataformaInstrumentada(NotificacoesLembretesManager.plataforma, prefsObs)
        NotificacoesLembretesManager.plataforma = plat

        val geracao = NotificacoesLembretesManager.ativarSessao(context, "escopo-opaco-A")
        assertTrue(
            agendarT(
                context = context,
                id = 55,
                escopoConta = "escopo-opaco-A",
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
        eventos.clear()

        val entrouSecaoCritica = CountDownLatch(1)
        val liberarPublicacao = CountDownLatch(1)
        val logoutIniciado = CountDownLatch(1)
        val logoutConcluido = CountDownLatch(1)
        val logoutFinalizou = AtomicBoolean(false)

        plat.aoPublicar = {
            eventos.add("publicacao:inicio")
            entrouSecaoCritica.countDown()
            assertTrue(
                "Barreira de liberação da publicação não foi acionada a tempo",
                liberarPublicacao.await(5, TimeUnit.SECONDS),
            )
            eventos.add("publicacao:fim")
        }

        val intent = Intent(context, LembreteAlarmeReceiver::class.java).apply {
            action = NotificacoesLembretesManager.ACTION_DISPARAR_LEMBRETE
            putExtra(NotificacoesLembretesManager.EXTRA_ID, 55)
            putExtra(NotificacoesLembretesManager.EXTRA_ESCOPO, "escopo-opaco-A")
            putExtra(NotificacoesLembretesManager.EXTRA_GERACAO, geracao)
            putExtra(NotificacoesLembretesManager.EXTRA_LEMBRETE_ID, "lem-55")
            putExtra(NotificacoesLembretesManager.EXTRA_ESTAGIO, "vencido")
            putExtra(NotificacoesLembretesManager.EXTRA_REVISAO, 1L)
        }

        val tAlarme = Thread({ LembreteAlarmeReceiver().onReceive(context, intent) }, "t-alarme")
        val tLogout = Thread({
            logoutIniciado.countDown()
            NotificacoesLembretesManager.invalidarSessaoELimpar(context, "escopo-opaco-A", null)
            eventos.add("logout:concluido")
            logoutFinalizou.set(true)
            logoutConcluido.countDown()
        }, "t-logout")

        // 1. Garante que a publicação entrou na seção crítica.
        tAlarme.start()
        assertTrue(
            "A publicação deveria ter entrado na seção crítica",
            entrouSecaoCritica.await(2, TimeUnit.SECONDS),
        )

        // 2. Inicia a revogação enquanto a publicação ainda mantém o lock
        //    e demonstra que a revogação fica bloqueada (não consegue concluir).
        tLogout.start()
        assertTrue(logoutIniciado.await(2, TimeUnit.SECONDS))

        val limiteEsperaBloqueioNs = System.nanoTime() + TimeUnit.SECONDS.toNanos(2)
        while (tLogout.state != Thread.State.BLOCKED &&
            !logoutFinalizou.get() &&
            System.nanoTime() < limiteEsperaBloqueioNs
        ) {
            Thread.yield()
        }
        assertEquals(
            "Sem lock compartilhado, a thread de revogação não ficaria BLOCKED durante a publicação",
            Thread.State.BLOCKED,
            tLogout.state,
        )
        assertFalse(
            "Revogação não pode concluir enquanto a publicação está na seção crítica",
            logoutConcluido.await(50, TimeUnit.MILLISECONDS),
        )
        assertFalse(logoutFinalizou.get())

        // 3. Libera a publicação e verifica ordem determinística de conclusão.
        liberarPublicacao.countDown()
        tAlarme.join(5_000)
        tLogout.join(5_000)
        assertTrue(entregaPersistida.await(2, TimeUnit.SECONDS))
        assertTrue(logoutConcluido.await(2, TimeUnit.SECONDS))

        val idxPubInicio = eventos.indexOf("publicacao:inicio")
        val idxPubFim = eventos.indexOf("publicacao:fim")
        val idxEntrega = eventos.indexOf("entrega:registrada")
        val idxInval = eventos.indexOf("invalidacao:persistida")
        val idxLogoutFim = eventos.indexOf("logout:concluido")
        assertTrue("Eventos inesperados: $eventos", idxPubInicio >= 0)
        assertTrue("Ordem esperada publicacao:inicio < publicacao:fim ($eventos)", idxPubInicio < idxPubFim)
        assertTrue("Ordem esperada publicacao:fim < entrega:registrada ($eventos)", idxPubFim < idxEntrega)
        assertTrue("Ordem esperada entrega:registrada < invalidacao:persistida ($eventos)", idxEntrega < idxInval)
        assertTrue("Ordem esperada invalidacao:persistida < logout:concluido ($eventos)", idxInval < idxLogoutFim)

        // 4. Após revogação, sessão está revogada e NENHUMA nova publicação é autorizada.
        val store = NotificacoesLembretesStore(prefsObs)
        assertFalse(store.autorizado)
        assertTrue(store.listarAgendamentos().isEmpty())
        assertTrue(shadowOf(notificationManager).allNotifications.isEmpty())

        plat.aoPublicar = null
        val publicacoesAntes = plat.publicacoesChamadas.get()
        LembreteAlarmeReceiver().onReceive(context, intent)
        val exibiuImediato = exibirAgoraT(
            context = context,
            id = 56,
            escopoConta = "escopo-opaco-A",
            geracaoSessao = geracao,
            lembreteId = "lem-56",
            estagio = "proximo",
        )
        assertFalse(exibiuImediato)
        assertEquals(publicacoesAntes, plat.publicacoesChamadas.get())
    }

    @Test
    fun cancelarELimparEmissaoRetornamFalseQuandoCamadaNativaFalha() {
        val prefsReais =
            context.getSharedPreferences("meusveiculos_notif_auth", Context.MODE_PRIVATE)
        val prefsFalha = SharedPreferencesComFalha(prefsReais)
        val plat = PlataformaInstrumentada(NotificacoesLembretesManager.plataforma, prefsFalha)
        NotificacoesLembretesManager.plataforma = plat

        val geracao = NotificacoesLembretesManager.ativarSessao(context, "escopo-opaco-X")
        assertTrue(
            agendarT(
                context = context,
                id = 61,
                escopoConta = "escopo-opaco-X",
                geracaoSessao = geracao,
                lembreteId = "lem-61",
                estagio = "proximo",
                dispararEmUtcMs = System.currentTimeMillis() + 60_000L,
                fusoIana = "America/Sao_Paulo",
                dataAno = 2027,
                dataMes = 5,
                dataDia = 20,
                horaMinutos = 480,
            ),
        )
        assertTrue(
            exibirAgoraT(
                context = context,
                id = 62,
                escopoConta = "escopo-opaco-X",
                geracaoSessao = geracao,
                lembreteId = "lem-62",
                estagio = "vencido",
            ),
        )

        plat.falharCancelarAlarme = true
        assertFalse(NotificacoesLembretesManager.cancelar(context, 61))
        plat.falharCancelarAlarme = false

        prefsFalha.falharCommit = true
        assertFalse(NotificacoesLembretesManager.cancelar(context, 61))
        assertFalse(NotificacoesLembretesManager.limparEmissao(context, "escopo-opaco-X", "lem-62", null))

        prefsFalha.falharCommit = false
        assertTrue(NotificacoesLembretesManager.cancelar(context, 61))
        assertTrue(NotificacoesLembretesManager.limparEmissao(context, "escopo-opaco-X", "lem-62", null))
    }

    @Test
    fun bootComSessaoAtivaPreservaEReagendaEBootAposLogoutBloqueia() {
        val plat = PlataformaInstrumentada(NotificacoesLembretesManager.plataforma)
        plat.fusoOverride = TimeZone.getTimeZone("America/Sao_Paulo")
        NotificacoesLembretesManager.plataforma = plat

        val geracao = NotificacoesLembretesManager.ativarSessao(context, "contaA")
        assertTrue(
            agendarT(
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

    @Test
    fun toqueNaNotificacaoAbreAppPeloFluxoNormalSemExtrasNemDadosDeSessao() {
        val plat = PlataformaInstrumentada(NotificacoesLembretesManager.plataforma)
        NotificacoesLembretesManager.plataforma = plat

        val geracao = NotificacoesLembretesManager.ativarSessao(context, "escopo-opaco-T")
        assertTrue(
            exibirAgoraT(
                context = context,
                id = 71,
                escopoConta = "escopo-opaco-T",
                geracaoSessao = geracao,
                lembreteId = "lem-71",
                estagio = "vencido",
            ),
        )

        val notificacao = shadowOf(notificationManager).allNotifications.single()
        // Texto estritamente genérico.
        assertEquals(
            NotificacoesLembretesManager.TITULO_GENERICO,
            notificacao.extras.getCharSequence(Notification.EXTRA_TITLE),
        )
        assertEquals(
            NotificacoesLembretesManager.CORPO_GENERICO,
            notificacao.extras.getCharSequence(Notification.EXTRA_TEXT),
        )
        // O toque abre a MainActivity de forma explícita, sem ação, dados, categorias ou extras:
        // nenhuma conta, rota ou registro pode ser restaurado/navegado a partir da notificação.
        val intentToque = shadowOf(notificacao.contentIntent).savedIntent
        assertEquals(MainActivity::class.java.name, intentToque.component?.className)
        assertEquals(null, intentToque.action)
        assertEquals(null, intentToque.data)
        assertTrue(intentToque.categories.isNullOrEmpty())
        assertTrue(
            "Intent do toque não pode carregar extras: ${intentToque.extras?.keySet()}",
            intentToque.extras == null || intentToque.extras!!.isEmpty,
        )
        assertEquals(0, notificacao.actions?.size ?: 0)
    }

    @Test
    fun trocaDeContaRevogaAnteriorBloqueiaAlarmeObsoletoEPermiteApenasNovoEscopo() {
        val plat = PlataformaInstrumentada(NotificacoesLembretesManager.plataforma)
        NotificacoesLembretesManager.plataforma = plat

        val gA = NotificacoesLembretesManager.ativarSessao(context, "escopo-opaco-A")
        assertTrue(
            agendarT(
                context = context,
                id = 91,
                escopoConta = "escopo-opaco-A",
                geracaoSessao = gA,
                lembreteId = "lem-A",
                estagio = "proximo",
                dispararEmUtcMs = System.currentTimeMillis() + 60_000L,
                fusoIana = "America/Sao_Paulo",
                dataAno = 2027,
                dataMes = 5,
                dataDia = 1,
                horaMinutos = 480,
            ),
        )

        // Troca direta de conta: A -> B em uma única invalidação.
        val resp = NotificacoesLembretesManager.invalidarSessaoELimpar(
            context,
            "escopo-opaco-A",
            "escopo-opaco-B",
        )
        assertEquals("limpo", resp["resultado"])
        val store = NotificacoesLembretesStore(context)
        assertEquals("escopo-opaco-B", store.escopoAtivo)
        assertTrue(store.geracaoSessao > gA)
        assertTrue(store.listarAgendamentos().isEmpty())

        // Alarme obsoleto da conta A não publica nada.
        val intentA = Intent(context, LembreteAlarmeReceiver::class.java).apply {
            action = NotificacoesLembretesManager.ACTION_DISPARAR_LEMBRETE
            putExtra(NotificacoesLembretesManager.EXTRA_ID, 91)
            putExtra(NotificacoesLembretesManager.EXTRA_ESCOPO, "escopo-opaco-A")
            putExtra(NotificacoesLembretesManager.EXTRA_GERACAO, gA)
            putExtra(NotificacoesLembretesManager.EXTRA_LEMBRETE_ID, "lem-A")
            putExtra(NotificacoesLembretesManager.EXTRA_ESTAGIO, "proximo")
            putExtra(NotificacoesLembretesManager.EXTRA_REVISAO, 1L)
        }
        LembreteAlarmeReceiver().onReceive(context, intentA)
        assertEquals(0, plat.publicacoesChamadas.get())
        assertTrue(shadowOf(notificationManager).allNotifications.isEmpty())

        // Tentativas com escopo A (ainda que com geração nova) também são recusadas.
        assertFalse(
            exibirAgoraT(
                context, 92, "escopo-opaco-A", store.geracaoSessao, "lem-A2", "proximo",
            ),
        )
        // O novo escopo B opera normalmente.
        assertTrue(
            exibirAgoraT(
                context, 93, "escopo-opaco-B", store.geracaoSessao, "lem-B", "proximo",
            ),
        )
    }

    @Test
    fun exibirAgoraDetalhadoDistingueMotivosDaRecusa() {
        @Suppress("LocalVariableName") val R = NotificacoesLembretesManager.ResultadoExibicao.entries.associateBy { it.name }
        val geracao = NotificacoesLembretesManager.ativarSessao(context, "escopo-det")

        // Sessão inválida (geração incorreta) e id inválido não publicam.
        assertEquals(
            R.getValue("SESSAO_INVALIDA"),
            exibirAgoraDetalhadoT(context, 70, "escopo-det", geracao + 1, "lem-d", "proximo"),
        )
        assertEquals(
            R.getValue("FALHA"),
            exibirAgoraDetalhadoT(context, 0, "escopo-det", geracao, "lem-d", "proximo"),
        )

        // Sem permissão de notificação: não registra emissão e permite nova tentativa.
        shadowOf(RuntimeEnvironment.getApplication()).denyPermissions(Manifest.permission.POST_NOTIFICATIONS)
        assertEquals(
            R.getValue("SEM_PERMISSAO"),
            exibirAgoraDetalhadoT(context, 70, "escopo-det", geracao, "lem-d", "proximo"),
        )
        shadowOf(RuntimeEnvironment.getApplication()).grantPermissions(Manifest.permission.POST_NOTIFICATIONS)

        // Publicada; repetir o mesmo estágio é "já registrada" e não duplica.
        assertEquals(
            R.getValue("PUBLICADA"),
            exibirAgoraDetalhadoT(context, 70, "escopo-det", geracao, "lem-d", "proximo"),
        )
        assertEquals(
            R.getValue("JA_REGISTRADA"),
            exibirAgoraDetalhadoT(context, 71, "escopo-det", geracao, "lem-d", "proximo"),
        )
        assertEquals(1, shadowOf(notificationManager).allNotifications.size)
        // A API booleana permanece equivalente a "publicada".
        assertFalse(exibirAgoraT(context, 72, "escopo-det", geracao, "lem-d", "proximo"))
    }
}
