package com.meusveiculos.meus_veiculos

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Receiver próprio de boot, atualização de pacote e mudança de fuso/relógio
 * (exported = false).
 *
 * Impede que sessões encerradas ou com limpeza pendente tenham notificações
 * reagendadas após reinicialização do dispositivo.
 */
class LembreteBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context?, intent: Intent?) {
        if (context == null || intent == null) return
        val acao = intent.action ?: return
        if (acao == Intent.ACTION_BOOT_COMPLETED ||
            acao == Intent.ACTION_MY_PACKAGE_REPLACED ||
            acao == Intent.ACTION_TIMEZONE_CHANGED ||
            acao == Intent.ACTION_TIME_CHANGED ||
            acao == "android.intent.action.QUICKBOOT_POWERON" ||
            acao == "com.htc.intent.action.QUICKBOOT_POWERON"
        ) {
            NotificacoesLembretesManager.reagendarAposBootOuTempo(context.applicationContext)
        }
    }
}
