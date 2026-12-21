package com.meusveiculos.meus_veiculos

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread

/**
 * Salvar e abrir arquivos pelo seletor do Android (backup local). Não pede
 * permissão de armazenamento: o acesso vale só para o arquivo escolhido.
 */
open class ArquivosActivity : FlutterActivity() {
    private var pendente: Pair<MethodCall, MethodChannel.Result>? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "meusveiculos/arquivos")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "salvar" -> escolher(call, result, Intent(Intent.ACTION_CREATE_DOCUMENT)
                        .setType("application/json")
                        .putExtra(Intent.EXTRA_TITLE, call.argument<String>("nome")), SALVAR)
                    "abrir" -> escolher(call, result, Intent(Intent.ACTION_OPEN_DOCUMENT)
                        .setType("*/*"), ABRIR)
                    else -> result.notImplemented()
                }
            }
    }

    private fun escolher(call: MethodCall, result: MethodChannel.Result, intent: Intent, codigo: Int) {
        if (pendente != null) return result.error("ocupado", null, null)
        pendente = call to result
        try {
            startActivityForResult(intent.addCategory(Intent.CATEGORY_OPENABLE), codigo)
        } catch (_: ActivityNotFoundException) {
            pendente = null
            result.error("sem_seletor", null, null)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != SALVAR && requestCode != ABRIR) {
            return super.onActivityResult(requestCode, resultCode, data)
        }
        val (call, result) = pendente ?: return
        pendente = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            // Cancelado.
            return result.success(if (requestCode == SALVAR) false else null)
        }
        thread {
            try {
                val resposta: Any? = if (requestCode == SALVAR) gravar(uri, call) else ler(uri, call)
                runOnUiThread {
                    if (resposta == GRANDE_DEMAIS) result.error("grande_demais", null, null)
                    else result.success(resposta)
                }
            } catch (_: Exception) {
                runOnUiThread { result.error("falha", null, null) }
            }
        }
    }

    private fun gravar(uri: Uri, call: MethodCall): Boolean {
        // "wt" trunca um arquivo já existente antes de escrever.
        contentResolver.openOutputStream(uri, "wt")!!.use { it.write(call.argument<ByteArray>("bytes")!!) }
        return true
    }

    private fun ler(uri: Uri, call: MethodCall): Any {
        val maximo = call.argument<Int>("maximo")!!
        contentResolver.openInputStream(uri)!!.use { entrada ->
            val saida = java.io.ByteArrayOutputStream()
            val bloco = ByteArray(8192)
            while (true) {
                val lidos = entrada.read(bloco)
                if (lidos < 0) return saida.toByteArray()
                saida.write(bloco, 0, lidos)
                if (saida.size() > maximo) return GRANDE_DEMAIS
            }
        }
    }

    private companion object {
        const val SALVAR = 7101
        const val ABRIR = 7102
        const val GRANDE_DEMAIS = "grande_demais"
    }
}
