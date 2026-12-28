package com.nextinfor.cadence_alarm

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** Chegou a hora: põe o serviço para tocar. */
class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val alarm = Alarms.find(context, intent.getIntExtra(Alarms.EXTRA_ID, 0)) ?: return
        Alarms.forget(context, alarm.id)
        try {
            RingService.ring(context, alarm)
        } catch (_: RuntimeException) {
            // O sistema não deixou abrir o serviço: ao menos avisa.
            Ringing.showMissed(context, alarm)
        }
    }
}

/** Depois de reiniciar o aparelho ou atualizar o app, agenda tudo de novo. */
class RescheduleReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val now = System.currentTimeMillis()
        for (alarm in Alarms.all(context)) {
            if (alarm.time >= now - LATE_LIMIT) {
                // O que passou há pouco toca assim que der.
                Alarms.schedule(context, alarm.copy(time = maxOf(alarm.time, now + 5_000)))
            } else {
                Alarms.forget(context, alarm.id)
                Ringing.showMissed(context, alarm)
            }
        }
    }

    private companion object {
        const val LATE_LIMIT = 60 * 60_000L
    }
}
