package com.meusveiculos.meus_veiculos

import android.Manifest
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone

class MainActivity : ArquivosActivity() {
    private var canalFuso: MethodChannel? = null
    private var canalNotificacoes: MethodChannel? = null
    private var receptorFuso: BroadcastReceiver? = null
    private var resultadoPermissaoPendente: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        val canal = MethodChannel(messenger, "meusveiculos/fuso_horario")
        canal.setMethodCallHandler { call, result ->
            when (call.method) {
                "obterFusoIana" -> result.success(TimeZone.getDefault().id)
                else -> result.notImplemented()
            }
        }
        canalFuso = canal

        val canalNotif = MethodChannel(messenger, "meusveiculos/notificacoes")
        canalNotif.setMethodCallHandler { call, result ->
            when (call.method) {
                "inicializar" -> {
                    NotificacoesLembretesManager.garantirCanal(applicationContext)
                    NotificacoesLembretesManager.recuperarLimpezaPendente(applicationContext)
                    result.success(true)
                }

                "solicitarPermissao" -> solicitarPermissaoNotificacao(result)

                "ativarSessao" -> {
                    val escopo = call.argument<String>("escopoConta") ?: ""
                    val geracao = NotificacoesLembretesManager.ativarSessao(
                        applicationContext,
                        escopo,
                    )
                    result.success(geracao)
                }

                "invalidarSessao" -> {
                    val escopoAnterior = call.argument<String>("escopoAnterior")
                    val proximoEscopo = call.argument<String>("proximoEscopo")
                    val resposta = NotificacoesLembretesManager.invalidarSessaoELimpar(
                        applicationContext,
                        escopoAnterior,
                        proximoEscopo,
                    )
                    result.success(resposta)
                }

                "recuperarLimpezaPendente" -> {
                    val ok = NotificacoesLembretesManager.recuperarLimpezaPendente(applicationContext)
                    result.success(ok)
                }

                "agendar" -> {
                    val id = call.argument<Int>("id") ?: -1
                    val escopo = call.argument<String>("escopoConta") ?: ""
                    val geracao = (call.argument<Number>("geracaoSessao"))?.toLong() ?: -1L
                    val lembreteId = call.argument<String>("lembreteId") ?: ""
                    val estagio = call.argument<String>("estagio") ?: ""
                    val dispararEmUtcMs = (call.argument<Number>("dispararEmUtcMs"))?.toLong() ?: 0L
                    val fusoIana = call.argument<String>("fusoIana") ?: TimeZone.getDefault().id
                    val dataAno = call.argument<Int>("dataAno") ?: 0
                    val dataMes = call.argument<Int>("dataMes") ?: 0
                    val dataDia = call.argument<Int>("dataDia") ?: 0
                    val horaMinutos = call.argument<Int>("horaMinutos") ?: 0
                    val ok = NotificacoesLembretesManager.agendar(
                        context = applicationContext,
                        id = id,
                        escopoConta = escopo,
                        geracaoSessao = geracao,
                        lembreteId = lembreteId,
                        estagio = estagio,
                        dispararEmUtcMs = dispararEmUtcMs,
                        fusoIana = fusoIana,
                        dataAno = dataAno,
                        dataMes = dataMes,
                        dataDia = dataDia,
                        horaMinutos = horaMinutos,
                        revisao = (call.argument<Number>("revisaoCriterios"))?.toLong() ?: 0L,
                    )
                    result.success(ok)
                }

                "exibirAgora" -> {
                    val id = call.argument<Int>("id") ?: -1
                    val escopo = call.argument<String>("escopoConta") ?: ""
                    val geracao = (call.argument<Number>("geracaoSessao"))?.toLong() ?: -1L
                    val lembreteId = call.argument<String>("lembreteId") ?: ""
                    val estagio = call.argument<String>("estagio") ?: ""
                    val resultado = NotificacoesLembretesManager.exibirAgoraDetalhado(
                        context = applicationContext,
                        id = id,
                        escopoConta = escopo,
                        geracaoSessao = geracao,
                        lembreteId = lembreteId,
                        estagio = estagio,
                        revisao = (call.argument<Number>("revisaoCriterios"))?.toLong() ?: 0L,
                    )
                    result.success(resultado.codigo)
                }

                "cancelar" -> {
                    val id = call.argument<Int>("id") ?: -1
                    val ok = NotificacoesLembretesManager.cancelar(applicationContext, id)
                    result.success(ok)
                }

                "cancelarTodas" -> {
                    // Propaga o resultado: cancelamento parcial NUNCA é sucesso.
                    val ok = try {
                        NotificacoesLembretesManager.cancelarTodas(applicationContext)
                    } catch (_: Throwable) {
                        false
                    }
                    result.success(ok)
                }

                "limparEmissao" -> {
                    val escopo = call.argument<String>("escopoConta") ?: ""
                    val lembreteId = call.argument<String>("lembreteId") ?: ""
                    val estagio = call.argument<String>("estagio")
                    val revisao = (call.argument<Number>("revisaoCriterios"))?.toLong()
                    val ok = NotificacoesLembretesManager.limparEmissao(
                        applicationContext,
                        escopo,
                        lembreteId,
                        estagio,
                        revisao,
                    )
                    result.success(ok)
                }

                "iniciarTransicao" -> {
                    val ok = NotificacoesLembretesManager.iniciarTransicao(
                        applicationContext,
                        call.argument<String>("escopoConta") ?: "",
                        call.argument<String>("lembreteId") ?: "",
                        (call.argument<Number>("revisaoPendente"))?.toLong() ?: 0L,
                    )
                    result.success(ok)
                }

                "autorizarRevisao" -> {
                    val ok = NotificacoesLembretesManager.autorizarRevisao(
                        applicationContext,
                        call.argument<String>("escopoConta") ?: "",
                        call.argument<String>("lembreteId") ?: "",
                        (call.argument<Number>("revisao"))?.toLong() ?: 0L,
                    )
                    result.success(ok)
                }

                "sincronizarAutorizacoes" -> {
                    val bruto = call.argument<Map<String, Any?>>("vigentes") ?: emptyMap()
                    val vigentes = bruto.mapNotNull { (k, v) ->
                        (v as? Number)?.toLong()?.let { k to it }
                    }.toMap()
                    val ok = NotificacoesLembretesManager.sincronizarAutorizacoes(
                        applicationContext,
                        call.argument<String>("escopoConta") ?: "",
                        vigentes,
                    )
                    result.success(ok)
                }

                "resolverIntencao" -> {
                    val codigo = NotificacoesLembretesManager.resolverIntencao(
                        applicationContext,
                        call.argument<Int>("id") ?: -1,
                        call.argument<Boolean>("descartar") ?: false,
                    )
                    result.success(codigo)
                }

                "iniciarRestauracao" -> result.success(
                    NotificacoesLembretesManager.iniciarRestauracao(
                        applicationContext,
                        call.argument<String>("escopoConta") ?: "",
                        (call.argument<Number>("geracaoSessao"))?.toLong() ?: 0L,
                        call.argument<String>("token") ?: "",
                        (call.argument<Number>("geracaoDrift"))?.toLong() ?: -1L,
                    ),
                )

                "confirmarRestauracao" -> result.success(
                    NotificacoesLembretesManager.confirmarRestauracao(
                        applicationContext,
                        call.argument<String>("escopoConta") ?: "",
                        (call.argument<Number>("geracaoSessao"))?.toLong() ?: 0L,
                        call.argument<String>("token") ?: "",
                    ),
                )

                "liberarRestauracao" -> result.success(
                    NotificacoesLembretesManager.liberarRestauracao(
                        applicationContext,
                        call.argument<String>("escopoConta") ?: "",
                        (call.argument<Number>("geracaoSessao"))?.toLong() ?: 0L,
                        call.argument<String>("token") ?: "",
                    ),
                )

                "finalizarRestauracao" -> result.success(
                    NotificacoesLembretesManager.finalizarRestauracao(
                        applicationContext,
                        call.argument<String>("escopoConta") ?: "",
                        (call.argument<Number>("geracaoSessao"))?.toLong() ?: 0L,
                        call.argument<String>("token") ?: "",
                    ),
                )

                "cancelarRestauracao" -> result.success(
                    NotificacoesLembretesManager.cancelarRestauracao(
                        applicationContext,
                        call.argument<String>("escopoConta") ?: "",
                        (call.argument<Number>("geracaoSessao"))?.toLong() ?: 0L,
                        call.argument<String>("token") ?: "",
                    ),
                )

                "obterRestauracao" -> result.success(
                    NotificacoesLembretesManager.obterRestauracao(
                        applicationContext,
                        call.argument<String>("escopoConta") ?: "",
                    ),
                )

                "ressincronizarRestauracoes" -> result.success(
                    NotificacoesLembretesManager.ressincronizarRestauracoes(applicationContext),
                )

                "retomarPendencias" -> {
                    result.success(NotificacoesLembretesManager.retomarPendencias(applicationContext))
                }

                "obterEstado" -> {
                    val estado = NotificacoesLembretesManager.obterEstadoParaDart(applicationContext)
                    result.success(estado)
                }

                else -> result.notImplemented()
            }
        }
        canalNotificacoes = canalNotif

        val receptor = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                val acao = intent?.action ?: return
                if (acao == Intent.ACTION_TIMEZONE_CHANGED || acao == Intent.ACTION_TIME_CHANGED) {
                    canalFuso?.invokeMethod("fusoOuRelogioAlterado", TimeZone.getDefault().id)
                }
            }
        }
        val filtro = IntentFilter().apply {
            addAction(Intent.ACTION_TIMEZONE_CHANGED)
            addAction(Intent.ACTION_TIME_CHANGED)
        }
        ContextCompat.registerReceiver(this, receptor, filtro, ContextCompat.RECEIVER_NOT_EXPORTED)
        receptorFuso = receptor
    }

    private fun solicitarPermissaoNotificacao(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            result.success(NotificacoesLembretesManager.temPermissaoNotificacao(applicationContext))
            return
        }
        if (ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.POST_NOTIFICATIONS,
            ) == PackageManager.PERMISSION_GRANTED
        ) {
            result.success(true)
            return
        }
        if (resultadoPermissaoPendente != null) {
            result.success(false)
            return
        }
        resultadoPermissaoPendente = result
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            REQ_POST_NOTIFICATIONS,
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_POST_NOTIFICATIONS) {
            val concedida = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            val pendente = resultadoPermissaoPendente
            resultadoPermissaoPendente = null
            pendente?.success(concedida)
        }
    }

    override fun onDestroy() {
        receptorFuso?.let {
            try {
                unregisterReceiver(it)
            } catch (_: IllegalArgumentException) {
                // Já desregistrado.
            }
        }
        receptorFuso = null
        canalFuso = null
        canalNotificacoes = null
        resultadoPermissaoPendente = null
        super.onDestroy()
    }

    companion object {
        private const val REQ_POST_NOTIFICATIONS = 9042
    }
}
