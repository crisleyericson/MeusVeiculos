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
                    )
                    result.success(ok)
                }

                "exibirAgora" -> {
                    val id = call.argument<Int>("id") ?: -1
                    val escopo = call.argument<String>("escopoConta") ?: ""
                    val geracao = (call.argument<Number>("geracaoSessao"))?.toLong() ?: -1L
                    val lembreteId = call.argument<String>("lembreteId") ?: ""
                    val estagio = call.argument<String>("estagio") ?: ""
                    val ok = NotificacoesLembretesManager.exibirAgora(
                        context = applicationContext,
                        id = id,
                        escopoConta = escopo,
                        geracaoSessao = geracao,
                        lembreteId = lembreteId,
                        estagio = estagio,
                    )
                    result.success(ok)
                }

                "cancelar" -> {
                    val id = call.argument<Int>("id") ?: -1
                    NotificacoesLembretesManager.cancelar(applicationContext, id)
                    result.success(null)
                }

                "cancelarTodas" -> {
                    NotificacoesLembretesManager.cancelarTodas(applicationContext)
                    result.success(null)
                }

                "limparEmissao" -> {
                    val escopo = call.argument<String>("escopoConta") ?: ""
                    val lembreteId = call.argument<String>("lembreteId") ?: ""
                    val estagio = call.argument<String>("estagio")
                    NotificacoesLembretesManager.limparEmissao(
                        applicationContext,
                        escopo,
                        lembreteId,
                        estagio,
                    )
                    result.success(null)
                }

                "definirReconstrucaoPendente" -> {
                    val pendente = call.argument<Boolean>("pendente") ?: false
                    val ok = NotificacoesLembretesManager.definirReconstrucaoPendente(
                        applicationContext,
                        pendente,
                    )
                    result.success(ok)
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
