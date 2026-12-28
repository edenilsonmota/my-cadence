package com.nextinfor.cadence_alarm

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import org.json.JSONObject

/** Um alarme de tarefa. [payload] é o id da tarefa; [nag], um "avisar de novo". */
data class Alarm(
    val id: Int,
    val time: Long,
    val title: String,
    val body: String,
    val payload: String,
    val lang: String,
    val nag: Boolean,
) {
    fun toJson(): String = JSONObject()
        .put("id", id)
        .put("time", time)
        .put("title", title)
        .put("body", body)
        .put("payload", payload)
        .put("lang", lang)
        .put("nag", nag)
        .toString()

    companion object {
        fun fromJson(json: String): Alarm = JSONObject(json).run {
            Alarm(
                id = getInt("id"),
                time = getLong("time"),
                title = getString("title"),
                body = getString("body"),
                payload = getString("payload"),
                lang = getString("lang"),
                nag = getBoolean("nag"),
            )
        }
    }
}

/** Alarmes à espera: o relógio é do sistema, a lista fica guardada para o reinício. */
object Alarms {
    const val EXTRA_ID = "id"

    private fun store(context: Context) =
        context.getSharedPreferences("cadence_alarms", Context.MODE_PRIVATE)

    fun all(context: Context): List<Alarm> =
        store(context).all.values.mapNotNull { value ->
            runCatching { Alarm.fromJson(value as String) }.getOrNull()
        }

    fun find(context: Context, id: Int): Alarm? =
        store(context).getString("$id", null)?.let { json ->
            runCatching { Alarm.fromJson(json) }.getOrNull()
        }

    fun forget(context: Context, id: Int) {
        // commit: o processo pode acabar logo depois.
        store(context).edit().remove("$id").commit()
    }

    fun schedule(context: Context, alarm: Alarm) {
        store(context).edit().putString("${alarm.id}", alarm.toJson()).commit()
        val manager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val fire = firePi(context, alarm.id)
        try {
            manager.setAlarmClock(
                AlarmManager.AlarmClockInfo(alarm.time, openAppPi(context)),
                fire,
            )
        } catch (_: SecurityException) {
            // Sem permissão de alarme exato: pode atrasar, mas toca.
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, alarm.time, fire)
        }
    }

    fun cancel(context: Context, id: Int) {
        val manager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        manager.cancel(firePi(context, id))
        forget(context, id)
    }

    /** Toca de novo daqui a [minutes]; cala os "avisar de novo" que cairiam antes. */
    fun snooze(context: Context, alarm: Alarm, minutes: Int) {
        val until = System.currentTimeMillis() + minutes * 60_000L
        all(context)
            .filter { it.nag && it.payload == alarm.payload && it.time <= until }
            .forEach { cancel(context, it.id) }
        schedule(context, alarm.copy(time = until))
    }

    private fun firePi(context: Context, id: Int): PendingIntent =
        PendingIntent.getBroadcast(
            context,
            id,
            Intent(context, AlarmReceiver::class.java).putExtra(EXTRA_ID, id),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

    private fun openAppPi(context: Context): PendingIntent? =
        context.packageManager.getLaunchIntentForPackage(context.packageName)?.let {
            PendingIntent.getActivity(
                context,
                0,
                it,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }
}
