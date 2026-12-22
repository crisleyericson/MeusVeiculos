package com.meusveiculos.meus_veiculos

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config

/**
 * Regressões do protocolo de revisão, publicação com intenção durável,
 * retenção/retentativas, cancelamento geral e recuperação após morte do
 * processo (cada "morte" é simulada descartando o estado em memória e abrindo
 * novas instâncias sobre o mesmo `SharedPreferences`).
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class NotificacoesLembretesRevisaoNativeTest {

    private lateinit var context: Context
    private lateinit var alarmManager: AlarmManager
    private lateinit var notificationManager: NotificationManager
    private val escopo = "escopo-opaco"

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
        prefsReais().edit().clear().commit()
    }

    @After
    fun tearDown() {
        NotificacoesLembretesManager.restaurarPlataformaPadrao()
        NotificacoesLembretesStore.resetarEstadoMemoriaParaTeste()
    }

    private fun prefsReais(): SharedPreferences =
        context.getSharedPreferences("meusveiculos_notif_auth", Context.MODE_PRIVATE)

    /** Falha `commit()` de forma determinística (ou após um número de commits). */
    private class PrefsComFalha(
        private val delegate: SharedPreferences,
        var falharCommit: Boolean = false,
        var commitsAteFalhar: Int = -1,
    ) : SharedPreferences by delegate {
        override fun edit(): SharedPreferences.Editor {
            val inner = delegate.edit()
            return object : SharedPreferences.Editor by inner {
                override fun putString(key: String?, value: String?) = apply { inner.putString(key, value) }
                override fun putLong(key: String?, value: Long) = apply { inner.putLong(key, value) }
                override fun putBoolean(key: String?, value: Boolean) = apply { inner.putBoolean(key, value) }
                override fun putInt(key: String?, value: Int) = apply { inner.putInt(key, value) }
                override fun remove(key: String?) = apply { inner.remove(key) }
                override fun clear() = apply { inner.clear() }
                override fun commit(): Boolean {
                    if (commitsAteFalhar == 0) return false
                    if (commitsAteFalhar > 0) commitsAteFalhar--
                    if (falharCommit) return false
                    return inner.commit()
                }

                override fun apply() {
                    if (!falharCommit) inner.apply()
                }
            }
        }
    }

    private open class Plat(
        val base: NotificacoesLembretesManager.Plataforma,
        val prefs: SharedPreferences? = null,
    ) : NotificacoesLembretesManager.Plataforma {
        var falharCancelarAlarmeIds = mutableSetOf<Int>()
        var falharAgendarRetentativa = false
        var falharAgendarAlarme = false
        var aposPublicar: (() -> Unit)? = null
        var publicacoes = 0
        var agoraMs: Long? = null
        val retentativas = mutableListOf<Triple<Int, Int, Long>>()
        var ativaOverride: Boolean? = null

        override fun criarStore(context: Context): NotificacoesLembretesStore =
            if (prefs != null) NotificacoesLembretesStore(prefs) else base.criarStore(context)

        override fun temPermissaoNotificacao(context: Context) = true
        override fun agendarAlarme(
            context: Context,
            registro: NotificacoesLembretesStore.RegistroAgendamento,
        ): Boolean {
            if (falharAgendarAlarme) throw SecurityException("alarme")
            return base.agendarAlarme(context, registro)
        }

        override fun agendarRetentativa(
            context: Context,
            registro: NotificacoesLembretesStore.RegistroAgendamento,
            tentativa: Int,
        ): Boolean {
            if (falharAgendarRetentativa) throw SecurityException("retentativa")
            retentativas.add(Triple(registro.id, tentativa, registro.dispararEmUtcMs))
            return base.agendarRetentativa(context, registro, tentativa)
        }

        override fun cancelarAlarme(context: Context, id: Int) {
            if (id in falharCancelarAlarmeIds) throw IllegalStateException("cancelar $id")
            base.cancelarAlarme(context, id)
        }

        override fun notificacaoAtiva(context: Context, id: Int): Boolean =
            ativaOverride ?: base.notificacaoAtiva(context, id)

        override fun publicarNotificacaoGenerica(context: Context, id: Int): Boolean {
            publicacoes++
            val ok = base.publicarNotificacaoGenerica(context, id)
            aposPublicar?.invoke()
            return ok
        }

        override fun cancelarNotificacao(context: Context, id: Int) =
            base.cancelarNotificacao(context, id)

        override fun cancelarTodasNotificacoes(context: Context) =
            base.cancelarTodasNotificacoes(context)

        override fun agoraMs(): Long = agoraMs ?: base.agoraMs()
        override fun fusoAtual() = base.fusoAtual()
    }

    private fun instalar(prefs: SharedPreferences? = null): Plat {
        val plat = Plat(NotificacoesLembretesManager.plataforma, prefs)
        NotificacoesLembretesManager.plataforma = plat
        return plat
    }

    /** Morte do processo: descarta memória e instala plataforma nova sobre as mesmas prefs. */
    private fun morrerEReiniciar(prefs: SharedPreferences? = null): Plat {
        NotificacoesLembretesStore.resetarEstadoMemoriaParaTeste()
        NotificacoesLembretesManager.restaurarPlataformaPadrao()
        return instalar(prefs)
    }

    private fun store() = NotificacoesLembretesStore(context)

    private fun agendar(id: Int, lembrete: String, revisao: Long, estagio: String = "vencido"): Boolean {
        val geracao = store().geracaoSessao
        return NotificacoesLembretesManager.agendar(
            context = context,
            id = id,
            escopoConta = escopo,
            geracaoSessao = geracao,
            lembreteId = lembrete,
            estagio = estagio,
            dispararEmUtcMs = System.currentTimeMillis() + 3_600_000L,
            fusoIana = "America/Sao_Paulo",
            dataAno = 2027,
            dataMes = 5,
            dataDia = 1,
            horaMinutos = 480,
            revisao = revisao,
        )
    }

    private fun intentAlarme(
        id: Int,
        lembrete: String,
        revisao: Long,
        estagio: String = "vencido",
        tentativa: Int = 0,
    ) = Intent(context, LembreteAlarmeReceiver::class.java).apply {
        action = NotificacoesLembretesManager.ACTION_DISPARAR_LEMBRETE
        putExtra(NotificacoesLembretesManager.EXTRA_ID, id)
        putExtra(NotificacoesLembretesManager.EXTRA_ESCOPO, escopo)
        putExtra(NotificacoesLembretesManager.EXTRA_GERACAO, store().geracaoSessao)
        putExtra(NotificacoesLembretesManager.EXTRA_LEMBRETE_ID, lembrete)
        putExtra(NotificacoesLembretesManager.EXTRA_ESTAGIO, estagio)
        putExtra(NotificacoesLembretesManager.EXTRA_REVISAO, revisao)
        putExtra(NotificacoesLembretesManager.EXTRA_TENTATIVA, tentativa)
    }

    private fun disparar(
        id: Int,
        lembrete: String,
        revisao: Long,
        tentativa: Int = 0,
    ): NotificacoesLembretesManager.ResultadoAlarme =
        NotificacoesLembretesManager.processarAlarmeRecebido(
            context,
            intentAlarme(id, lembrete, revisao, tentativa = tentativa),
        )

    private fun ativarEAutorizar(vararg pares: Pair<String, Long>): Long {
        val geracao = NotificacoesLembretesManager.ativarSessao(context, escopo)
        assertTrue(geracao > 0)
        for ((l, r) in pares) assertTrue(NotificacoesLembretesManager.autorizarRevisao(context, escopo, l, r))
        return geracao
    }

    private fun exibir(id: Int, lembrete: String, revisao: Long, estagio: String = "vencido") =
        NotificacoesLembretesManager.exibirAgoraDetalhado(
            context, id, escopo, store().geracaoSessao, lembrete, estagio, revisao,
        )

    // ------------------------------------------------------------------
    // 1. Falha de commit de registrarEntrega — caminho imediato
    // ------------------------------------------------------------------

    @Test
    fun falhaDeCommitDaConfirmacaoNoCaminhoImediatoNuncaRetornaPublicada() {
        val prefs = PrefsComFalha(prefsReais())
        val plat = instalar(prefs)
        ativarEAutorizar("lem" to 1L)
        // A intenção é gravada; o commit da confirmação falha logo após o notify.
        plat.aposPublicar = { prefs.falharCommit = true }

        val r = exibir(10, "lem", 1L)

        assertEquals(NotificacoesLembretesManager.ResultadoExibicao.PUBLICADA_NAO_CONFIRMADA, r)
        assertEquals(1, plat.publicacoes)
        assertEquals(1, shadowOf(notificationManager).allNotifications.size)
        prefs.falharCommit = false
        val s = NotificacoesLembretesStore(prefs)
        // Sem confirmação durável: nenhuma entrega/emissão; a intenção persiste.
        assertTrue(NotificacoesLembretesManager.obterEstadoParaDart(context)["entregasConfirmadas"].let { (it as List<*>).isEmpty() })
        assertNotNull(s.obterIntencao(10))
        assertEquals(
            NotificacoesLembretesStore.DiagnosticoExibicao.OK,
            s.diagnosticarExibicao(10, escopo, s.geracaoSessao, "lem", "vencido", 1L),
        )
    }

    @Test
    fun falhaDeCommitDaIntencaoImpedeAPublicacao() {
        val prefs = PrefsComFalha(prefsReais())
        val plat = instalar(prefs)
        ativarEAutorizar("lem" to 1L)
        prefs.falharCommit = true

        val r = exibir(11, "lem", 1L)

        assertEquals(NotificacoesLembretesManager.ResultadoExibicao.FALHA, r)
        assertEquals(0, plat.publicacoes)
        assertTrue(shadowOf(notificationManager).allNotifications.isEmpty())
    }

    @Test
    fun recuperacaoPromoveIntencaoSemRepublicarQuandoANotificacaoAindaEstaAtiva() {
        val prefs = PrefsComFalha(prefsReais())
        val plat = instalar(prefs)
        ativarEAutorizar("lem" to 1L)
        plat.aposPublicar = { prefs.falharCommit = true }
        exibir(12, "lem", 1L)
        prefs.falharCommit = false
        plat.aposPublicar = null
        val publicacoesAntes = plat.publicacoes

        // Morte do processo e reinício: a intenção sobrevive no armazenamento.
        val plat2 = morrerEReiniciar(prefs)
        plat2.ativaOverride = true
        val resultado = NotificacoesLembretesManager.resolverIntencao(context, 12, false)

        assertEquals("promovida", resultado)
        assertEquals(publicacoesAntes, plat.publicacoes)
        assertEquals(0, plat2.publicacoes)
        val estado = NotificacoesLembretesManager.obterEstadoParaDart(context)
        assertEquals(1, (estado["entregasConfirmadas"] as List<*>).size)
        assertTrue((estado["intencoesPendentes"] as List<*>).isEmpty())
    }

    @Test
    fun ausenciaNaBandejaNaoProvaQueNuncaFoiExibidaEPoliticaEhRepublicar() {
        val prefs = PrefsComFalha(prefsReais())
        val plat = instalar(prefs)
        ativarEAutorizar("lem" to 1L)
        plat.aposPublicar = { prefs.falharCommit = true }
        exibir(13, "lem", 1L)
        prefs.falharCommit = false
        plat.aposPublicar = null
        plat.ativaOverride = false // usuário pode ter dispensado, ou nunca exibiu

        val resultado = NotificacoesLembretesManager.resolverIntencao(context, 13, false)

        assertEquals("republicada", resultado)
        assertEquals(2, plat.publicacoes) // at-least-once, nunca exactly-once
        // Mesmo id: substitui, não duplica na bandeja.
        assertEquals(1, shadowOf(notificationManager).allNotifications.size)
    }

    // ------------------------------------------------------------------
    // 2. Falha de commit de registrarEntrega — receiver
    // ------------------------------------------------------------------

    @Test
    fun receiverComFalhaDeCommitAgendaRetentativaDe5MinNaoConfirmaEPreservaARefenciaAposEsgotar() {
        val prefs = PrefsComFalha(prefsReais())
        val plat = instalar(prefs)
        ativarEAutorizar("lem" to 1L)
        assertTrue(agendar(20, "lem", 1L))
        plat.agoraMs = 1_000_000L
        plat.aposPublicar = { prefs.falharCommit = true }

        // Tentativa original + 3 retentativas falham; a 4ª falha esgota.
        var r = disparar(20, "lem", 1L, tentativa = 0)
        assertEquals(NotificacoesLembretesManager.ResultadoAlarme.NOVA_TENTATIVA_AGENDADA, r)
        assertEquals(Triple(20, 1, 1_000_000L + 5 * 60_000L), plat.retentativas.last())
        // O contador viaja no PendingIntent: o limite vale mesmo sem persistência.
        r = disparar(20, "lem", 1L, tentativa = 1)
        assertEquals(NotificacoesLembretesManager.ResultadoAlarme.NOVA_TENTATIVA_AGENDADA, r)
        r = disparar(20, "lem", 1L, tentativa = 2)
        assertEquals(NotificacoesLembretesManager.ResultadoAlarme.NOVA_TENTATIVA_AGENDADA, r)
        assertEquals(listOf(1, 2, 3), plat.retentativas.map { it.second })
        r = disparar(20, "lem", 1L, tentativa = 3)
        assertEquals(NotificacoesLembretesManager.ResultadoAlarme.ESGOTADA, r)
        assertEquals(3, plat.retentativas.size)

        prefs.falharCommit = false
        val s = NotificacoesLembretesStore(prefs)
        // Esgotamento NÃO elimina a referência, NÃO confirma e NÃO marca entrega.
        val reg = s.listarAgendamentos().single()
        assertEquals(20, reg.id)
        assertEquals(0L, reg.entregueEmUtcMs)
        assertTrue(
            (NotificacoesLembretesManager.obterEstadoParaDart(context)["entregasConfirmadas"] as List<*>).isEmpty(),
        )
    }

    @Test
    fun esgotamentoDasRetentativasFicaDisponivelParaRecuperacaoPosterior() {
        val plat = instalar()
        ativarEAutorizar("lem" to 1L)
        assertTrue(agendar(21, "lem", 1L))
        plat.falharPublicarParaTeste()
        val r = disparar(21, "lem", 1L, tentativa = NotificacoesLembretesManager.MAX_RETENTATIVAS)
        assertEquals(NotificacoesLembretesManager.ResultadoAlarme.ESGOTADA, r)
        val reg = store().listarAgendamentos().single()
        assertTrue(reg.esgotado)

        // Reinicialização: o registro (referência) continua; sincronizar rearma com alarme NOVO.
        morrerEReiniciar()
        shadowOf(alarmManager).scheduledAlarms.toList().forEach { it.operation?.let { op -> alarmManager.cancel(op) } }
        assertTrue(shadowOf(alarmManager).scheduledAlarms.isEmpty())
        NotificacoesLembretesManager.ativarSessao(context, escopo)
        assertTrue(
            NotificacoesLembretesManager.sincronizarAutorizacoes(context, escopo, mapOf("lem" to 1L)),
        )
        val rearmado = store().listarAgendamentos().single()
        assertFalse(rearmado.esgotado)
        assertEquals(1, shadowOf(alarmManager).scheduledAlarms.size)
        // ... e a publicação passa a funcionar quando a causa some.
        assertEquals(NotificacoesLembretesManager.ResultadoAlarme.PUBLICADA, disparar(21, "lem", 1L))
    }

    @Test
    fun receiverCujaConfirmacaoFalhaNuncaRetornaPublicadaEMantemIntencao() {
        val prefs = PrefsComFalha(prefsReais())
        val plat = instalar(prefs)
        ativarEAutorizar("lem" to 1L)
        assertTrue(agendar(22, "lem", 1L))
        plat.aposPublicar = { prefs.falharCommit = true }

        val r = disparar(22, "lem", 1L)

        assertTrue(r != NotificacoesLembretesManager.ResultadoAlarme.PUBLICADA)
        prefs.falharCommit = false
        val s = NotificacoesLembretesStore(prefs)
        assertNotNull(s.obterIntencao(22))
        assertEquals(0L, s.listarAgendamentos().single().entregueEmUtcMs)
    }

    // ------------------------------------------------------------------
    // 3. cancelarTodas — falha parcial
    // ------------------------------------------------------------------

    @Test
    fun cancelarTodasComFalhaParcialRetornaFalsePreservaReferenciaERecuperaIdempotente() {
        val plat = instalar()
        ativarEAutorizar("a" to 1L, "b" to 1L)
        assertTrue(agendar(30, "a", 1L))
        assertTrue(agendar(31, "b", 1L))
        plat.falharCancelarAlarmeIds.add(31)

        assertFalse(NotificacoesLembretesManager.cancelarTodas(context))

        val s = store()
        // Cancelamento parcial: 30 removido; 31 preservado (referência) e pendente de limpeza.
        assertEquals(listOf(31), s.listarAgendamentos().map { it.id })
        assertEquals(listOf(31), s.obterIdsPendentesLimpeza())
        assertTrue(s.limpezaPendente)

        // Reinicialização + falha persistente: continua falso, referências intactas.
        val plat2 = morrerEReiniciar()
        plat2.falharCancelarAlarmeIds.add(31)
        assertFalse(NotificacoesLembretesManager.cancelarTodas(context))
        assertEquals(listOf(31), store().listarAgendamentos().map { it.id })

        // Recuperação idempotente quando o AlarmManager volta.
        plat2.falharCancelarAlarmeIds.clear()
        assertTrue(NotificacoesLembretesManager.cancelarTodas(context))
        assertTrue(store().listarAgendamentos().isEmpty())
        assertTrue(NotificacoesLembretesManager.cancelarTodas(context)) // idempotente
    }

    @Test
    fun cancelarTodasFalhaQuandoNaoConseguePersistirOsIdsPendentesDeLimpeza() {
        val prefs = PrefsComFalha(prefsReais())
        val plat = instalar(prefs)
        ativarEAutorizar("a" to 1L)
        assertTrue(agendar(32, "a", 1L))
        plat.falharCancelarAlarmeIds.add(32)
        // Nenhum commit é possível: nem a remoção nem a persistência das pendências.
        prefs.falharCommit = true

        assertFalse(NotificacoesLembretesManager.cancelarTodas(context))

        prefs.falharCommit = false
        // Referência preservada no armazenamento; o chamador (Dart) preserva o Drift.
        assertEquals(listOf(32), NotificacoesLembretesStore(prefs).listarAgendamentos().map { it.id })
        assertFalse(NotificacoesLembretesStore(prefs).autorizado) // fail-closed
    }

    @Test
    fun cancelarTodasSemFalhasRetornaTrue() {
        instalar()
        ativarEAutorizar("a" to 1L)
        assertTrue(agendar(33, "a", 1L))
        assertTrue(NotificacoesLembretesManager.cancelarTodas(context))
        assertTrue(store().listarAgendamentos().isEmpty())
    }

    // ------------------------------------------------------------------
    // 4. A → B → A e A → B → C
    // ------------------------------------------------------------------

    @Test
    fun aBAEmissaoDaPrimeiraRevisaoNaoBloqueiaNemRevalidaATerceira() {
        instalar()
        ativarEAutorizar("lem" to 1L)
        assertEquals(NotificacoesLembretesManager.ResultadoExibicao.PUBLICADA, exibir(40, "lem", 1L))

        // Edita para B (rev 2) e volta para A (rev 3): valores iguais, revisão nova.
        assertTrue(NotificacoesLembretesManager.iniciarTransicao(context, escopo, "lem", 2L))
        assertTrue(NotificacoesLembretesManager.autorizarRevisao(context, escopo, "lem", 2L))
        assertTrue(NotificacoesLembretesManager.iniciarTransicao(context, escopo, "lem", 3L))
        assertTrue(NotificacoesLembretesManager.autorizarRevisao(context, escopo, "lem", 3L))

        // A entrega da revisão 1 não se revalida: gate recusa a revisão 1...
        assertEquals(
            NotificacoesLembretesStore.DiagnosticoExibicao.REVISAO_OBSOLETA,
            store().diagnosticarExibicao(40, escopo, store().geracaoSessao, "lem", "vencido", 1L),
        )
        // ... e a emissão antiga NÃO bloqueia a revisão 3 (dedup é por revisão).
        assertEquals(NotificacoesLembretesManager.ResultadoExibicao.PUBLICADA, exibir(41, "lem", 3L))
        // Mas a dedup da MESMA revisão continua valendo.
        assertEquals(NotificacoesLembretesManager.ResultadoExibicao.JA_REGISTRADA, exibir(42, "lem", 3L))
    }

    @Test
    fun aBCRevisaoObsoletaNaoPublicaERegistroAntigoEhDescartado() {
        val plat = instalar()
        ativarEAutorizar("lem" to 1L)
        assertTrue(agendar(43, "lem", 1L))
        assertTrue(NotificacoesLembretesManager.iniciarTransicao(context, escopo, "lem", 2L))
        assertTrue(NotificacoesLembretesManager.autorizarRevisao(context, escopo, "lem", 2L))
        // O registro da revisão 1 foi descartado e o alarme cancelado.
        assertTrue(store().listarAgendamentos().isEmpty())
        // Um alarme antigo que ainda chegue não publica.
        assertEquals(NotificacoesLembretesManager.ResultadoAlarme.BLOQUEADA, disparar(43, "lem", 1L))
        assertEquals(0, plat.publicacoes)
    }

    @Test
    fun limparEmissaoDeRevisaoAnteriorNaoEliminaAEmissaoValidaDaAtual() {
        instalar()
        ativarEAutorizar("lem" to 1L)
        assertEquals(NotificacoesLembretesManager.ResultadoExibicao.PUBLICADA, exibir(44, "lem", 1L))
        assertTrue(NotificacoesLembretesManager.autorizarRevisao(context, escopo, "lem", 2L))
        assertEquals(NotificacoesLembretesManager.ResultadoExibicao.PUBLICADA, exibir(45, "lem", 2L))

        assertTrue(NotificacoesLembretesManager.limparEmissao(context, escopo, "lem", "vencido", 1L))

        // A emissão da revisão 2 segue valendo (dedup preservada).
        assertEquals(NotificacoesLembretesManager.ResultadoExibicao.JA_REGISTRADA, exibir(46, "lem", 2L))
    }

    // ------------------------------------------------------------------
    // 5. Edição concorrente com publicação pendente / alarme durante transição
    // ------------------------------------------------------------------

    @Test
    fun alarmeDisparadoDuranteTransicaoInterrompidaFicaRetidoDuravelmenteECSobreviveAMorteDoProcesso() {
        val plat = instalar()
        ativarEAutorizar("lem" to 1L)
        assertTrue(agendar(50, "lem", 1L))
        // N1 ocorre e o processo morre antes do D.
        assertTrue(NotificacoesLembretesManager.iniciarTransicao(context, escopo, "lem", 2L))
        val r = disparar(50, "lem", 1L)
        assertEquals(NotificacoesLembretesManager.ResultadoAlarme.RETIDA, r)
        assertEquals(0, plat.publicacoes)

        val plat2 = morrerEReiniciar()
        // Persistido: retido, não cancelado, não consumido.
        val reg = store().listarAgendamentos().single()
        assertTrue(reg.retido)
        assertEquals(0L, reg.entregueEmUtcMs)
        // O boot NÃO arma nem descarta enquanto a transição não for resolvida.
        shadowOf(alarmManager).scheduledAlarms.toList().forEach { it.operation?.let { op -> alarmManager.cancel(op) } }
        LembreteBootReceiver().onReceive(context, Intent(Intent.ACTION_BOOT_COMPLETED))
        assertTrue(shadowOf(alarmManager).scheduledAlarms.isEmpty())
        assertTrue(store().listarAgendamentos().single().retido)

        // Recuperação (Drift ficou em rev 1): reautoriza e rearma com alarme NOVO —
        // sem presumir que o alarme original ainda existe (foi cancelado acima).
        assertTrue(NotificacoesLembretesManager.autorizarRevisao(context, escopo, "lem", 1L))
        assertEquals(1, shadowOf(alarmManager).scheduledAlarms.size)
        assertFalse(store().listarAgendamentos().single().retido)
        // E o aviso legítimo é entregue (nenhuma supressão indevida).
        assertEquals(NotificacoesLembretesManager.ResultadoAlarme.PUBLICADA, disparar(50, "lem", 1L))
        assertEquals(1, plat2.publicacoes)
    }

    @Test
    fun alarmeRetidoDeRevisaoSuperadaEhDescartadoSemPublicarNotificacaoObsoleta() {
        val plat = instalar()
        ativarEAutorizar("lem" to 1L)
        assertTrue(agendar(51, "lem", 1L))
        assertTrue(NotificacoesLembretesManager.iniciarTransicao(context, escopo, "lem", 2L))
        assertEquals(NotificacoesLembretesManager.ResultadoAlarme.RETIDA, disparar(51, "lem", 1L))

        // O Drift persistiu a revisão 2 (morte entre D e N2): recuperação autoriza a 2.
        morrerEReiniciar()
        assertTrue(NotificacoesLembretesManager.autorizarRevisao(context, escopo, "lem", 2L))

        assertTrue(store().listarAgendamentos().isEmpty())
        assertEquals(0, plat.publicacoes)
        assertTrue(shadowOf(notificationManager).allNotifications.isEmpty())
    }

    @Test
    fun publicacaoImediataDuranteATransicaoEhRecusadaComoRevisaoObsoleta() {
        instalar()
        ativarEAutorizar("lem" to 1L)
        assertTrue(NotificacoesLembretesManager.iniciarTransicao(context, escopo, "lem", 2L))
        assertEquals(
            NotificacoesLembretesManager.ResultadoExibicao.REVISAO_OBSOLETA,
            exibir(52, "lem", 1L),
        )
        assertTrue(shadowOf(notificationManager).allNotifications.isEmpty())
    }

    @Test
    fun iniciarTransicaoComFalhaDeCommitRetornaFalseENaoAlteraAAutorizacao() {
        val prefs = PrefsComFalha(prefsReais())
        instalar(prefs)
        ativarEAutorizar("lem" to 1L)
        prefs.falharCommit = true
        assertFalse(NotificacoesLembretesManager.iniciarTransicao(context, escopo, "lem", 2L))
        prefs.falharCommit = false
        val a = NotificacoesLembretesStore(prefs).obterAutorizacao(escopo, "lem")
        assertEquals(NotificacoesLembretesStore.AutorizacaoLembrete(1L, 0L), a)
    }

    // ------------------------------------------------------------------
    // 6. Recuperação de intenção cuja revisão foi invalidada
    // ------------------------------------------------------------------

    @Test
    fun intencaoComRevisaoInvalidadaNuncaEhRepublicadaENotificacaoObsoletaSaiDaBandeja() {
        val prefs = PrefsComFalha(prefsReais())
        val plat = instalar(prefs)
        ativarEAutorizar("lem" to 1L)
        plat.aposPublicar = { prefs.falharCommit = true }
        exibir(60, "lem", 1L)
        prefs.falharCommit = false
        plat.aposPublicar = null
        assertEquals(1, shadowOf(notificationManager).allNotifications.size)

        // A autorização da revisão 1 é invalidada SEM aplicar a política (cenário
        // defensivo: o resolvedor precisa revalidar por conta própria).
        assertTrue(NotificacoesLembretesStore(prefs).definirAutorizacao(escopo, "lem", 2L))
        val antes = plat.publicacoes
        morrerEReiniciar(prefs)

        assertEquals("descartada", NotificacoesLembretesManager.resolverIntencao(context, 60, false))
        assertEquals(antes, plat.publicacoes)
        assertTrue(shadowOf(notificationManager).allNotifications.isEmpty())
        assertNull(NotificacoesLembretesStore(prefs).obterIntencao(60))
    }

    @Test
    fun intencaoDeSessaoEncerradaEhDescartadaNaRecuperacao() {
        val prefs = PrefsComFalha(prefsReais())
        val plat = instalar(prefs)
        ativarEAutorizar("lem" to 1L)
        plat.aposPublicar = { prefs.falharCommit = true }
        exibir(61, "lem", 1L)
        prefs.falharCommit = false
        plat.aposPublicar = null
        val resp = NotificacoesLembretesManager.invalidarSessaoELimpar(context, escopo, null)
        assertEquals("limpo", resp["resultado"])
        // Logout apagou autorizações e intenções (garantia de logout preservada).
        assertTrue(NotificacoesLembretesStore(prefs).listarIntencoes().isEmpty())
        assertNull(NotificacoesLembretesStore(prefs).obterAutorizacao(escopo, "lem"))
        assertEquals("inexistente", NotificacoesLembretesManager.resolverIntencao(context, 61, false))
    }

    @Test
    fun dartPodeForcarDescarteDeIntencaoValidaPorEstadoDoLembrete() {
        val prefs = PrefsComFalha(prefsReais())
        val plat = instalar(prefs)
        ativarEAutorizar("lem" to 1L)
        plat.aposPublicar = { prefs.falharCommit = true }
        exibir(62, "lem", 1L)
        prefs.falharCommit = false
        plat.aposPublicar = null
        val antes = plat.publicacoes
        assertEquals("descartada", NotificacoesLembretesManager.resolverIntencao(context, 62, true))
        assertEquals(antes, plat.publicacoes)
        assertTrue(shadowOf(notificationManager).allNotifications.isEmpty())
    }

    // ------------------------------------------------------------------
    // 7. Identidade da notificação
    // ------------------------------------------------------------------

    @Test
    fun todoIdConhecidoPeloNativoFicaReservadoParaOLadoDart() {
        val prefs = PrefsComFalha(prefsReais())
        val plat = instalar(prefs)
        ativarEAutorizar("a" to 1L, "b" to 1L)
        assertTrue(agendar(70, "a", 1L))
        plat.aposPublicar = { prefs.falharCommit = true }
        exibir(71, "b", 1L)
        prefs.falharCommit = false
        @Suppress("UNCHECKED_CAST")
        val reservados = NotificacoesLembretesManager.obterEstadoParaDart(context)["idsReservados"] as List<Int>
        assertTrue(reservados.containsAll(listOf(70, 71)))
    }

    @Test
    fun registroDeOutraRevisaoNoMesmoIdNaoEhCanceladoPorAlarmeAntigo() {
        val plat = instalar()
        ativarEAutorizar("lem" to 2L)
        assertTrue(agendar(72, "lem", 2L))
        plat.falharCancelarAlarmeIds.clear()
        // Alarme da revisão 1 (reutilizando o id) chega: ignorado sem tocar na revisão 2.
        val r = disparar(72, "lem", 1L)
        assertEquals(NotificacoesLembretesManager.ResultadoAlarme.BLOQUEADA, r)
        assertEquals(listOf(72), store().listarAgendamentos().map { it.id })
        assertEquals(2L, store().listarAgendamentos().single().revisao)
    }

    // ------------------------------------------------------------------
    // 8. Linhas sem revisão (formato anterior) e logout
    // ------------------------------------------------------------------

    @Test
    fun registroSemRevisaoNuncaEhVigente() {
        instalar()
        ativarEAutorizar("lem" to 1L)
        // Registro de formato anterior (sem revisão) inserido diretamente.
        val legado = NotificacoesLembretesStore.RegistroAgendamento(
            id = 80, escopoConta = escopo, geracaoSessao = store().geracaoSessao, lembreteId = "lem",
            criterio = "data", estagio = "vencido", dispararEmUtcMs = System.currentTimeMillis() + 60_000,
            fusoIana = "America/Sao_Paulo", dataAno = 2027, dataMes = 1, dataDia = 1, horaMinutos = 480,
            entregueEmUtcMs = 0L,
        )
        assertFalse(store().registrarAgendamento(legado)) // revisão 0 nunca é vigente
    }

    @Test
    fun logoutRevogaAutorizacoesEBloqueiaAlarmesTardios() {
        val plat = instalar()
        ativarEAutorizar("lem" to 1L)
        assertTrue(agendar(81, "lem", 1L))
        val intent = intentAlarme(81, "lem", 1L)
        assertEquals("limpo", NotificacoesLembretesManager.invalidarSessaoELimpar(context, escopo, null)["resultado"])
        NotificacoesLembretesManager.processarAlarmeRecebido(context, intent)
        assertEquals(0, plat.publicacoes)
        assertTrue(store().listarAgendamentos().isEmpty())
    }

    private fun Plat.falharPublicarParaTeste() {
        // Faz o publicar falhar sem lançar: usa uma plataforma de notificação desabilitada.
        aposPublicar = null
        val originalBase = base
        NotificacoesLembretesManager.plataforma = object : NotificacoesLembretesManager.Plataforma by this {
            override fun publicarNotificacaoGenerica(context: Context, id: Int): Boolean = false
            override fun agendarRetentativa(
                context: Context,
                registro: NotificacoesLembretesStore.RegistroAgendamento,
                tentativa: Int,
            ): Boolean = originalBase.agendarRetentativa(context, registro, tentativa)
        }
    }
}
