package com.meusveiculos.meus_veiculos

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Receiver próprio de alarmes de lembretes (exported = false).
 * Valida a autorização persistente de sessão antes de exibir qualquer aviso.
 */
class LembreteAlarmeReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context?, intent: Intent?) {
        if (context == null || intent == null) return
        if (intent.action != NotificacoesLembretesManager.ACTION_DISPARAR_LEMBRETE) return
        NotificacoesLembretesManager.processarAlarmeRecebido(context.applicationContext, intent)
    }
}
