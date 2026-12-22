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
 * Protocolo de bloqueio persistente de restauração (Rodada 10). Cada "morte do
 * processo" descarta o estado em memória e abre novas instâncias sobre o mesmo
 * `SharedPreferences`.
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class NotificacoesLembretesRestauracaoNativeTest {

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

    /** Falha `commit()` de forma determinística; a memória do delegate NÃO é revertida. */
    private class PrefsComFalha(
        private val delegate: SharedPreferences,
        var falharCommit: Boolean = false,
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
                    // O disco NÃO recebe a gravação (descarta o editor interno).
                    if (falharCommit) return false
                    return inner.commit()
                }

                override fun apply() {
                    if (!falharCommit) inner.apply()
                }
            }
        }
    }

    private class Plat(
        val base: NotificacoesLembretesManager.Plataforma,
        val prefs: SharedPreferences? = null,
    ) : NotificacoesLembretesManager.Plataforma by base {
        var publicacoes = 0

        override fun criarStore(context: Context): NotificacoesLembretesStore =
            if (prefs != null) NotificacoesLembretesStore(prefs) else base.criarStore(context)

        override fun temPermissaoNotificacao(context: Context) = true

        override fun publicarNotificacaoGenerica(context: Context, id: Int): Boolean {
            publicacoes++
            return base.publicarNotificacaoGenerica(context, id)
        }
    }

    private fun instalar(prefs: SharedPreferences? = null): Plat {
        val plat = Plat(NotificacoesLembretesManager.plataforma, prefs)
        NotificacoesLembretesManager.plataforma = plat
        return plat
    }

    private fun morrerEReiniciar(prefs: SharedPreferences? = null): Plat {
        NotificacoesLembretesStore.resetarEstadoMemoriaParaTeste()
        NotificacoesLembretesManager.restaurarPlataformaPadrao()
        return instalar(prefs)
    }

    private fun store() = NotificacoesLembretesStore(context)

    private fun agendar(id: Int, lembrete: String, revisao: Long, estagio: String = "vencido"): Boolean =
        NotificacoesLembretesManager.agendar(
            context = context,
            id = id,
            escopoConta = escopo,
            geracaoSessao = store().geracaoSessao,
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

    private fun disparar(
        id: Int,
        lembrete: String,
        revisao: Long,
        geracao: Long = store().geracaoSessao,
        estagio: String = "vencido",
    ): NotificacoesLembretesManager.ResultadoAlarme {
        val intent = Intent(context, LembreteAlarmeReceiver::class.java).apply {
            action = NotificacoesLembretesManager.ACTION_DISPARAR_LEMBRETE
            putExtra(NotificacoesLembretesManager.EXTRA_ID, id)
            putExtra(NotificacoesLembretesManager.EXTRA_ESCOPO, escopo)
            putExtra(NotificacoesLembretesManager.EXTRA_GERACAO, geracao)
            putExtra(NotificacoesLembretesManager.EXTRA_LEMBRETE_ID, lembrete)
            putExtra(NotificacoesLembretesManager.EXTRA_ESTAGIO, estagio)
            putExtra(NotificacoesLembretesManager.EXTRA_REVISAO, revisao)
            putExtra(NotificacoesLembretesManager.EXTRA_TENTATIVA, 0)
        }
        return NotificacoesLembretesManager.processarAlarmeRecebido(context, intent)
    }

    private fun ativarEAutorizar(vararg pares: Pair<String, Long>): Long {
        val geracao = NotificacoesLembretesManager.ativarSessao(context, escopo)
        assertTrue(geracao > 0)
        for ((l, r) in pares) {
            assertTrue(NotificacoesLembretesManager.autorizarRevisao(context, escopo, l, r))
        }
        return geracao
    }

    private fun iniciar(token: String = "tok", g: Long = 0L, geracao: Long = store().geracaoSessao) =
        NotificacoesLembretesManager.iniciarRestauracao(context, escopo, geracao, token, g)

    private fun op(nome: String, token: String = "tok", geracao: Long = store().geracaoSessao): String =
        when (nome) {
            "confirmar" -> NotificacoesLembretesManager.confirmarRestauracao(context, escopo, geracao, token)
            "liberar" -> NotificacoesLembretesManager.liberarRestauracao(context, escopo, geracao, token)
            "finalizar" -> NotificacoesLembretesManager.finalizarRestauracao(context, escopo, geracao, token)
            "cancelar" -> NotificacoesLembretesManager.cancelarRestauracao(context, escopo, geracao, token)
            else -> error(nome)
        }

    private fun alarmesAgendados() = shadowOf(alarmManager).scheduledAlarms.size

    private fun notificacoes() = shadowOf(notificationManager).allNotifications.size

    // 1. Receiver bloqueado ------------------------------------------------

    @Test
    fun alarmeAntigoDuranteOBloqueioEhRetidoSemPublicarNemCancelar() {
        val plat = instalar()
        ativarEAutorizar("lem" to 1L)
        assertTrue(agendar(10, "lem", 1L))
        assertEquals("ok", iniciar())
        // Defesa em profundidade: o próprio gate de entrega recusa sob bloqueio.
        assertFalse(store().podeEntregar(10, escopo, store().geracaoSessao, "lem", "vencido", 1L))

        val r = disparar(10, "lem", 1L)

        assertEquals(NotificacoesLembretesManager.ResultadoAlarme.RETIDA, r)
        assertEquals(0, plat.publicacoes)
        assertEquals(0, notificacoes())
        val reg = store().listarAgendamentos().single()
        assertTrue(reg.retido)
        assertEquals(0L, reg.entregueEmUtcMs)
    }

    @Test
    fun alarmeAposCommitDoDriftMasAntesDeR2NaoPublica() {
        val plat = instalar()
        ativarEAutorizar("lem" to 1L)
        agendar(10, "lem", 1L)
        iniciar() // PREPARADA: Drift já confirmado, R2 ainda não ocorreu
        assertEquals(NotificacoesLembretesManager.ResultadoAlarme.RETIDA, disparar(10, "lem", 1L))
        assertEquals(0, plat.publicacoes)
        // R2 revoga as autorizações anteriores; continua bloqueado.
        assertEquals("ok", op("confirmar"))
        assertTrue(store().listarAutorizacoes(escopo).isEmpty())
        assertEquals(NotificacoesLembretesManager.ResultadoAlarme.RETIDA, disparar(10, "lem", 1L))
        assertEquals(0, plat.publicacoes)
    }

    @Test
    fun aposALiberacaoAlarmeAntigoSemAutorizacaoNovaNaoPublicaMasOVigentePublica() {
        val plat = instalar()
        ativarEAutorizar("lem" to 1L, "velho" to 1L)
        agendar(10, "lem", 1L)
        agendar(11, "velho", 1L)
        iniciar()
        op("confirmar")
        // Preparação: só "lem" continua vigente (revisão nova 2), "velho" desapareceu.
        assertTrue(NotificacoesLembretesManager.sincronizarAutorizacoes(context, escopo, mapOf("lem" to 2L)))
        assertTrue(agendar(12, "lem", 2L))
        assertEquals("ok", op("liberar"))

        assertEquals(NotificacoesLembretesManager.ResultadoAlarme.BLOQUEADA, disparar(11, "velho", 1L))
        assertEquals(NotificacoesLembretesManager.ResultadoAlarme.BLOQUEADA, disparar(10, "lem", 1L))
        assertEquals(0, plat.publicacoes)
        assertEquals(NotificacoesLembretesManager.ResultadoAlarme.PUBLICADA, disparar(12, "lem", 2L))
        assertEquals(1, plat.publicacoes)
    }

    // 2. Cancelamento: sem supressão ----------------------------------------

    @Test
    fun cancelarRestauracaoRearmaOAlarmeLegitimoRetidoEPublica() {
        val plat = instalar()
        ativarEAutorizar("lem" to 1L)
        agendar(10, "lem", 1L)
        iniciar()
        assertEquals(NotificacoesLembretesManager.ResultadoAlarme.RETIDA, disparar(10, "lem", 1L))
        assertEquals("ok", op("cancelar"))

        val reg = store().listarAgendamentos().single()
        assertFalse(reg.retido)
        assertEquals(NotificacoesLembretesManager.ResultadoAlarme.PUBLICADA, disparar(10, "lem", 1L))
        assertEquals(1, plat.publicacoes)
    }

    // 3. Persistência ---------------------------------------------------------

    @Test
    fun falhaDeCommitDoBloqueioEhDistinguivelEMemoriaAFrenteRetemTudo() {
        val prefs = PrefsComFalha(prefsReais())
        val plat = instalar(prefs)
        ativarEAutorizar("lem" to 1L)
        agendar(10, "lem", 1L)
        prefs.falharCommit = true

        assertEquals("falhaPersistencia", iniciar())
        // Memória à frente do disco: tudo retido neste processo (fail-closed).
        assertTrue(NotificacoesLembretesStore(prefs).bloqueioRestauracaoAtivo(escopo))
        prefs.falharCommit = false
        assertEquals(NotificacoesLembretesManager.ResultadoAlarme.RETIDA, disparar(10, "lem", 1L))
        assertEquals(0, plat.publicacoes)
        // A restauração abortou antes do Drift: a ressincronização persiste o
        // estado real (sem registro) e libera o bloqueio em memória.
        assertTrue(NotificacoesLembretesManager.ressincronizarRestauracoes(context))
        assertFalse(NotificacoesLembretesStore(prefs).bloqueioRestauracaoAtivo(escopo))
        assertEquals(NotificacoesLembretesManager.ResultadoAlarme.PUBLICADA, disparar(10, "lem", 1L))
    }

    @Test
    fun falhaDeCommitDaLiberacaoMantemBloqueioEMorteVoltaAConfirmada() {
        val prefs = PrefsComFalha(prefsReais())
        val plat = instalar(prefs)
        ativarEAutorizar("lem" to 1L)
        iniciar()
        op("confirmar")
        NotificacoesLembretesManager.sincronizarAutorizacoes(context, escopo, mapOf("lem" to 1L))
        agendar(10, "lem", 1L)
        prefs.falharCommit = true

        assertEquals("falhaPersistencia", op("liberar"))
        prefs.falharCommit = false
        // Divergência memória/disco: ainda bloqueado e distinguível como incerto.
        val (_, incerto) = NotificacoesLembretesStore(prefs).obterRestauracao(escopo)
        assertTrue(incerto)
        assertEquals(NotificacoesLembretesManager.ResultadoAlarme.RETIDA, disparar(10, "lem", 1L))
        assertEquals(0, plat.publicacoes)

        // Morte do processo: o disco ainda tem CONFIRMADA (a liberação não persistiu).
        morrerEReiniciar()
        val (reg, incerto2) = store().obterRestauracao(escopo)
        assertFalse(incerto2)
        assertEquals(NotificacoesLembretesStore.FASE_CONFIRMADA, reg!!.fase)
        assertTrue(store().bloqueioRestauracaoAtivo(escopo))
    }

    @Test
    fun ressincronizarPersisteERestauraOEstadoCoerente() {
        val prefs = PrefsComFalha(prefsReais())
        instalar(prefs)
        ativarEAutorizar("lem" to 1L)
        iniciar()
        op("confirmar")
        prefs.falharCommit = true
        assertEquals("falhaPersistencia", op("liberar"))
        assertFalse(NotificacoesLembretesManager.ressincronizarRestauracoes(context))
        prefs.falharCommit = false
        assertTrue(NotificacoesLembretesManager.ressincronizarRestauracoes(context))
        val (reg, incerto) = NotificacoesLembretesStore(prefs).obterRestauracao(escopo)
        assertFalse(incerto)
        // O disco manteve CONFIRMADA (a liberação nunca persistiu).
        assertEquals(NotificacoesLembretesStore.FASE_CONFIRMADA, reg!!.fase)
    }

    @Test
    fun bloqueioSobreviveAMorteDoProcessoEAoBoot() {
        instalar()
        ativarEAutorizar("lem" to 1L)
        agendar(10, "lem", 1L)
        iniciar()
        morrerEReiniciar()
        assertTrue(store().bloqueioRestauracaoAtivo(escopo))
        assertEquals(NotificacoesLembretesManager.ResultadoAlarme.RETIDA, disparar(10, "lem", 1L))
        assertEquals(0, notificacoes())

        // Boot: retido permanece retido; nenhum alarme novo é armado (sem ciclo).
        shadowOf(alarmManager).scheduledAlarms.toList().forEach { it.operation?.let { o -> alarmManager.cancel(o) } }
        NotificacoesLembretesManager.reagendarAposBootOuTempo(context)
        assertEquals(0, alarmesAgendados())
        assertTrue(store().listarAgendamentos().single().retido)
    }

    // 4. Logout, novo login e callbacks ----------------------------------------

    @Test
    fun logoutPreservaOReferenciaEONovoLoginNaoHabilitaAutorizacoesAntigas() {
        instalar()
        val gerAntiga = ativarEAutorizar("lem" to 1L)
        agendar(10, "lem", 1L)
        iniciar()
        op("confirmar")

        NotificacoesLembretesManager.invalidarSessaoELimpar(context, escopo, null)
        // Referência durável sobrevive; autorizações revogadas.
        assertNotNull(store().obterRestauracao(escopo).first)
        assertTrue(store().listarAutorizacoes(escopo).isEmpty())
        // Callback atrasado da sessão anterior nunca resolve a restauração.
        assertEquals("sessaoInvalida", op("finalizar", geracao = gerAntiga))
        assertEquals("sessaoInvalida", op("liberar", geracao = gerAntiga))

        // Novo login no mesmo escopo: geração nova, sem autorizações, ainda bloqueado.
        val gerNova = NotificacoesLembretesManager.ativarSessao(context, escopo)
        assertTrue(gerNova > gerAntiga)
        assertTrue(store().listarAutorizacoes(escopo).isEmpty())
        assertTrue(store().bloqueioRestauracaoAtivo(escopo))
        assertEquals("sessaoInvalida", op("finalizar", geracao = gerAntiga))
        // Token errado e fase errada nunca são sucesso.
        assertEquals("tokenInvalido", op("finalizar", token = "outro", geracao = gerNova))
        assertEquals("faseInvalida", op("finalizar", geracao = gerNova))
        assertEquals("ok", op("liberar", geracao = gerNova))
        assertEquals("ok", op("finalizar", geracao = gerNova))
        assertFalse(store().bloqueioRestauracaoAtivo(escopo))
    }

    @Test
    fun outroEscopoNaoHerdaOBloqueio() {
        instalar()
        ativarEAutorizar("lem" to 1L)
        iniciar()
        NotificacoesLembretesManager.invalidarSessaoELimpar(context, escopo, "escopo-B")
        assertFalse(store().bloqueioRestauracaoAtivo("escopo-B"))
        assertTrue(store().bloqueioRestauracaoAtivo(escopo))
        // Do escopo B não é possível cancelar o registro de A.
        assertEquals(
            "sessaoInvalida",
            NotificacoesLembretesManager.cancelarRestauracao(context, escopo, store().geracaoSessao, "tok"),
        )
        assertEquals(
            "inexistente",
            NotificacoesLembretesManager.cancelarRestauracao(context, "escopo-B", store().geracaoSessao, "tok"),
        )
    }

    // 5. Exclusividade e entradas inválidas ------------------------------------

    @Test
    fun segundaRestauracaoEhRecusadaEEntradasInvalidasNaoSaoSucesso() {
        instalar()
        ativarEAutorizar("lem" to 1L)
        assertEquals("tokenInvalido", iniciar(token = ""))
        assertEquals("tokenInvalido", iniciar(g = -1L))
        assertEquals("sessaoInvalida", iniciar(geracao = 99L))
        assertEquals("ok", iniciar(token = "a", g = 3L))
        assertEquals("jaExistente", iniciar(token = "b", g = 3L))
        // Fases: liberar/finalizar a partir de PREPARADA nunca são sucesso.
        assertEquals("faseInvalida", op("liberar", token = "a"))
        assertEquals("faseInvalida", op("finalizar", token = "a"))
        val reg = store().obterRestauracao(escopo).first!!
        assertEquals("a", reg.token)
        assertEquals(3L, reg.geracaoDrift)
        assertEquals("sessaoInvalida", NotificacoesLembretesManager.cancelarRestauracao(context, "nenhum", store().geracaoSessao, "a"))
    }

    // 6. Publicação / intenções / edição -----------------------------------------

    @Test
    fun exibirAgoraEhBloqueadoEResolverIntencaoPreservaAIntencao() {
        val plat = instalar()
        ativarEAutorizar("lem" to 1L)
        assertTrue(
            store().registrarIntencao(
                NotificacoesLembretesStore.Intencao(
                    id = 20, escopoConta = escopo, geracaoSessao = store().geracaoSessao,
                    lembreteId = "lem", criterio = "odometro", estagio = "vencido",
                    revisao = 1L, tentativaEmUtcMs = 1L,
                ),
            ),
        )
        iniciar()
        val r = NotificacoesLembretesManager.exibirAgoraDetalhado(
            context, 21, escopo, store().geracaoSessao, "lem", "vencido", 1L,
        )
        assertEquals(NotificacoesLembretesManager.ResultadoExibicao.RESTAURACAO_PENDENTE, r)
        assertEquals("restauracaoPendente", NotificacoesLembretesManager.resolverIntencao(context, 20, false))
        assertNotNull(store().obterIntencao(20))
        assertFalse(NotificacoesLembretesManager.iniciarTransicao(context, escopo, "lem", 2L))
        assertEquals(0, plat.publicacoes)
        // Liberada: a mesma publicação passa a ser possível.
        op("confirmar")
        NotificacoesLembretesManager.sincronizarAutorizacoes(context, escopo, mapOf("lem" to 1L))
        op("liberar")
        assertEquals(
            NotificacoesLembretesManager.ResultadoExibicao.PUBLICADA,
            NotificacoesLembretesManager.exibirAgoraDetalhado(
                context, 22, escopo, store().geracaoSessao, "lem", "vencido", 1L,
            ),
        )
    }

    @Test
    fun rearmeAposSincronizacaoEhAdiadoSobBloqueioEFeitoUmaVezNaLiberacao() {
        instalar()
        ativarEAutorizar("lem" to 1L)
        agendar(10, "lem", 1L)
        iniciar()
        disparar(10, "lem", 1L) // retido
        shadowOf(alarmManager).scheduledAlarms.toList().forEach { it.operation?.let { o -> alarmManager.cancel(o) } }
        op("confirmar")
        NotificacoesLembretesManager.sincronizarAutorizacoes(context, escopo, mapOf("lem" to 1L))
        // Sob bloqueio nada é rearmado (evita ciclo retido -> rearmado -> retido).
        assertEquals(0, alarmesAgendados())
        assertTrue(store().listarAgendamentos().single().retido)
        assertEquals("ok", op("liberar"))
        assertEquals(1, alarmesAgendados())
        assertFalse(store().listarAgendamentos().single().retido)
    }

    // 8. Registro corrompido/malformado (rodada 11) -------------------------

    private fun gravarRegistroBruto(json: String) {
        assertTrue(prefsReais().edit().putString("restauracoes_json", json).commit())
        NotificacoesLembretesStore.resetarEstadoMemoriaParaTeste()
    }

    private val entradasMalformadas = listOf(
        """{"$escopo": "texto"}""",
        """{"$escopo": null}""",
        """{"$escopo": []}""",
        """{"$escopo": 7}""",
        """{"$escopo": {}}""",
        """{"$escopo": {"token": "", "g": 0, "fase": "PUBLICANDO"}}""",
        """{"$escopo": {"token": "   ", "g": 0, "fase": "PUBLICANDO"}}""",
        """{"$escopo": {"g": 0, "fase": "PUBLICANDO"}}""",
        """{"$escopo": {"token": null, "g": 0, "fase": "PUBLICANDO"}}""",
        """{"$escopo": {"token": 123, "g": 0, "fase": "PUBLICANDO"}}""",
        """{"$escopo": {"token": "t", "g": "0", "fase": "PUBLICANDO"}}""",
        """{"$escopo": {"token": "t", "g": -1, "fase": "PUBLICANDO"}}""",
        """{"$escopo": {"token": "t", "g": 0.5, "fase": "PUBLICANDO"}}""",
        """{"$escopo": {"token": "t", "fase": "PUBLICANDO"}}""",
        """{"$escopo": {"token": "t", "g": 0, "fase": "LIBERADA"}}""",
        """{"$escopo": {"token": "t", "g": 0, "fase": null}}""",
        """{"$escopo": {"token": "t", "g": 0}}""",
    )

    @Test
    fun entradaMalformadaDoEscopoFalhaFechadoEmTodasAsOperacoes() {
        val plat = instalar()
        ativarEAutorizar("lem" to 1L)
        assertTrue(agendar(10, "lem", 1L))
        for (bruto in entradasMalformadas) {
            gravarRegistroBruto(bruto)
            assertTrue("deveria bloquear: $bruto", store().bloqueioRestauracaoAtivo(escopo))
            assertEquals(
                bruto,
                NotificacoesLembretesStore.DiagnosticoRestauracao.ENTRADA_MALFORMADA,
                store().diagnosticarRestauracao(escopo),
            )
            val (registro, incerto) = store().obterRestauracao(escopo)
            assertNull(bruto, registro)
            assertTrue(bruto, incerto)
            // Nenhuma operação do protocolo é sucesso nem destrói o registro.
            assertEquals(bruto, "estadoIncerto", iniciar("novo"))
            for (nome in listOf("confirmar", "liberar", "finalizar", "cancelar")) {
                assertEquals("$nome em $bruto", "estadoIncerto", op(nome))
            }
            // Receiver: não publica, não cancela.
            assertEquals(
                bruto,
                NotificacoesLembretesManager.ResultadoAlarme.RETIDA,
                disparar(10, "lem", 1L),
            )
            assertEquals(bruto, 0, plat.publicacoes)
            assertEquals(bruto, bruto.replace(" ", ""), prefsReais().getString("restauracoes_json", "")!!.replace(" ", ""))
        }
    }

    @Test
    fun tokenInvalidoOuVazioNuncaEhSucessoEmRegistroValido() {
        instalar()
        ativarEAutorizar("lem" to 1L)
        assertEquals("tokenInvalido", iniciar(""))
        assertEquals("tokenInvalido", iniciar("   "))
        assertEquals("ok", iniciar("tok"))
        for (nome in listOf("confirmar", "liberar", "finalizar", "cancelar")) {
            assertEquals(nome, "tokenInvalido", op(nome, token = ""))
            assertEquals(nome, "tokenInvalido", op(nome, token = "outro"))
        }
        assertTrue(store().bloqueioRestauracaoAtivo(escopo))
        assertEquals(
            NotificacoesLembretesStore.DiagnosticoRestauracao.PREPARADA,
            store().diagnosticarRestauracao(escopo),
        )
    }

    @Test
    fun jsonIlegivelBloqueiaTudoSemApagarERessincronizacaoFalha() {
        instalar()
        ativarEAutorizar("lem" to 1L)
        for (bruto in listOf("[]", "\"x\"", "null", "{", "", "[{\"a\":1}]")) {
            gravarRegistroBruto(bruto)
            assertTrue("deveria bloquear: $bruto", store().bloqueioRestauracaoAtivo(escopo))
            assertTrue(store().bloqueioRestauracaoAtivo("qualquer-outro-escopo"))
            assertEquals(
                bruto,
                NotificacoesLembretesStore.DiagnosticoRestauracao.REGISTRO_ILEGIVEL,
                store().diagnosticarRestauracao(escopo),
            )
            assertEquals(bruto, "estadoIncerto", iniciar())
            assertFalse(bruto, NotificacoesLembretesManager.ressincronizarRestauracoes(context))
            // O metadado corrompido é preservado para diagnóstico (nada é apagado).
            assertEquals(bruto, bruto, prefsReais().getString("restauracoes_json", null))
        }
    }

    @Test
    fun entradaMalformadaDeOutroEscopoNaoBloqueiaEscopoSaudavel() {
        instalar()
        ativarEAutorizar("lem" to 1L)
        gravarRegistroBruto("""{"outro-escopo": "lixo"}""")
        assertFalse(store().bloqueioRestauracaoAtivo(escopo))
        assertTrue(store().bloqueioRestauracaoAtivo("outro-escopo"))
        assertEquals(
            NotificacoesLembretesStore.DiagnosticoRestauracao.NENHUMA,
            store().diagnosticarRestauracao(escopo),
        )
        // Iniciar no escopo saudável preserva a entrada malformada alheia.
        assertEquals("ok", iniciar())
        val gravado = prefsReais().getString("restauracoes_json", "")!!
        assertTrue(gravado.contains("lixo"))
        assertTrue(store().bloqueioRestauracaoAtivo(escopo))
    }

    @Test
    fun registroValidoPublicandoContinuaLiberadoEDiagnosticaPublicando() {
        instalar()
        ativarEAutorizar("lem" to 1L)
        gravarRegistroBruto("""{"$escopo": {"token": "t", "g": 3, "fase": "PUBLICANDO"}}""")
        assertFalse(store().bloqueioRestauracaoAtivo(escopo))
        assertEquals(
            NotificacoesLembretesStore.DiagnosticoRestauracao.PUBLICANDO,
            store().diagnosticarRestauracao(escopo),
        )
        val mapa = NotificacoesLembretesManager.obterRestauracao(context, escopo)
        assertEquals("publicando", mapa["diagnostico"])
        assertEquals(3L, mapa["geracaoDrift"])
    }
}
