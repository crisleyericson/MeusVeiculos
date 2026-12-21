package com.meusveiculos.meus_veiculos

import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel

class DevelopmentActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "meusveiculos/dev_certificate")
            .setMethodCallHandler { call, result ->
                if (call.method == "certificate") {
                    try {
                        result.success(resources.openRawResource(R.raw.dev_ca).use { it.readBytes() })
                    } catch (_: Exception) {
                        result.error("missing_certificate", "Certificado Development indisponível", null)
                    }
                } else result.notImplemented()
            }
    }
}
