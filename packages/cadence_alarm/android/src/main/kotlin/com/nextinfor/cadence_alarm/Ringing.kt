package com.nextinfor.cadence_alarm

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.os.Build

/** Soneca de um toque; na tela, muda de [SNOOZE_STEP] em [SNOOZE_STEP]. */
const val SNOOZE_MINUTES = 5
const val SNOOZE_STEP = 5
const val SNOOZE_MAX = 60

/** Textos dos botões no idioma escolhido no app (não o do aparelho). */
class RingTexts(lang: String) {
    private val pick: (String, String, String) -> String = { pt, en, es ->
        when (lang) {
            "en" -> en
            "es" -> es
            else -> pt
        }
    }
    val snoozeWord = pick("Soneca", "Snooze", "Posponer")
    val snooze = "$snoozeWord $SNOOZE_MINUTES min"
    val minutes = pick("minutos", "minutes", "minutos")
    val less = pick("Menos 5 minutos", "5 minutes less", "5 minutos menos")
    val more = pick("Mais 5 minutos", "5 minutes more", "5 minutos más")
    val ringsAt = pick("toca às", "rings at", "suena a las")
    val now = pick("Agora", "Now", "Ahora")
    val completeShort = pick("Concluir", "Complete", "Completar")
    val stop = pick("Parar", "Stop", "Parar")
    val complete = pick("Concluir tarefa", "Complete task", "Completar tarea")
    val missed = pick("Alarme não atendido", "Missed alarm", "Alarma perdida")
    val ringingChannel = pick("Alarmes de tarefas", "Task alarms", "Alarmas de tareas")
    val missedChannel = pick("Alarmes não atendidos", "Missed alarms", "Alarmas perdidas")
}

/** Notificações do alarme: a que fica enquanto toca e a de quem não respondeu. */
object Ringing {
    /** O mesmo nome está em `cadence_alarm.dart` e no diagnóstico (`MainActivity`). */
    private const val CHANNEL = "alarmes_tocando"
    private const val MISSED_CHANNEL = "alarmes_perdidos"

    /** Canal antigo, em que o próprio som era da notificação. */
    private const val OLD_CHANNEL = "alarmes_tarefas"

    const val NOTIFICATION_ID = 0x0CADE

    private fun manager(context: Context) =
        context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

    private fun builder(context: Context, channel: String): Notification.Builder =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, channel)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context).setPriority(Notification.PRIORITY_MAX)
        }

    private fun createChannels(context: Context, texts: RingTexts) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = manager(context)
        manager.deleteNotificationChannel(OLD_CHANNEL)
        manager.createNotificationChannel(
            NotificationChannel(
                CHANNEL,
                texts.ringingChannel,
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                // O som e a vibração são do serviço.
                setSound(null, null)
                enableVibration(false)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            },
        )
        manager.createNotificationChannel(
            NotificationChannel(
                MISSED_CHANNEL,
                texts.missedChannel,
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                setSound(
                    RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION),
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                        .build(),
                )
            },
        )
    }

    fun notification(context: Context, alarm: Alarm): Notification {
        val texts = RingTexts(alarm.lang)
        createChannels(context, texts)
        val screen = PendingIntent.getActivity(
            context,
            0,
            Intent(context, RingActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        fun button(label: String, action: String) = Notification.Action.Builder(
            null,
            label,
            servicePi(context, action),
        ).build()
        return builder(context, CHANNEL)
            .setSmallIcon(R.drawable.cadence_ic_alarm)
            .setColor(Color.parseColor("#00796B"))
            .setContentTitle(alarm.title)
            .setContentText(alarm.body)
            .setCategory(Notification.CATEGORY_ALARM)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setContentIntent(screen)
            .setFullScreenIntent(screen, true)
            // No Android 14+ dá para arrastar para fora: vale como Parar.
            .setDeleteIntent(servicePi(context, RingService.ACTION_STOP))
            .addAction(button(texts.snooze, RingService.ACTION_SNOOZE))
            .addAction(button(texts.stop, RingService.ACTION_STOP))
            .addAction(button(texts.complete, RingService.ACTION_COMPLETE))
            .apply {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
                }
            }
            .build()
    }

    fun showMissed(context: Context, alarm: Alarm) {
        val texts = RingTexts(alarm.lang)
        createChannels(context, texts)
        val open = context.packageManager.getLaunchIntentForPackage(context.packageName)?.let {
            PendingIntent.getActivity(
                context,
                0,
                it,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }
        manager(context).notify(
            alarm.id,
            builder(context, MISSED_CHANNEL)
                .setSmallIcon(R.drawable.cadence_ic_alarm)
                .setColor(Color.parseColor("#00796B"))
                .setContentTitle(alarm.title)
                .setContentText(texts.missed)
                .setCategory(Notification.CATEGORY_ALARM)
                .setAutoCancel(true)
                .setContentIntent(open)
                .build(),
        )
    }

    private fun servicePi(context: Context, action: String): PendingIntent =
        PendingIntent.getService(
            context,
            0,
            RingService.intent(context, action),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
}
