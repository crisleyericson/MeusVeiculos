package com.meusveiculos.meus_veiculos

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone

class MainActivity : ArquivosActivity() {
    private var canalFuso: MethodChannel? = null
    private var receptorFuso: BroadcastReceiver? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val canal = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "meusveiculos/fuso_horario")
        canal.setMethodCallHandler { call, result ->
            when (call.method) {
                "obterFusoIana" -> result.success(TimeZone.getDefault().id)
                else -> result.notImplemented()
            }
        }
        canalFuso = canal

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
        super.onDestroy()
    }
}
