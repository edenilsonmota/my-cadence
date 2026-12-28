package com.nextinfor.cadence_alarm

import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator
import android.util.Log
import kotlin.math.ceil

/**
 * Toca o alarme: som de alarme do aparelho em repetição, volume alto (devolvido
 * no fim) e vibração, até a pessoa responder ou passarem [RING_LIMIT].
 */
class RingService : Service() {
    private val handler = Handler(Looper.getMainLooper())
    private var player: MediaPlayer? = null
    private var wakeLock: PowerManager.WakeLock? = null

    /**
     * Volume a devolver e o que foi posto no lugar. Fica guardado: se o sistema
     * encerrar o app no meio do toque, a próxima vez ainda devolve o certo.
     */
    private val volume by lazy { getSharedPreferences("cadence_ring", Context.MODE_PRIVATE) }

    private val audio by lazy { getSystemService(Context.AUDIO_SERVICE) as AudioManager }

    @Suppress("DEPRECATION")
    private val vibrator by lazy { getSystemService(Context.VIBRATOR_SERVICE) as Vibrator }

    private val sound = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_ALARM)
        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
        .build()

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val alarm = ringing
        when (intent?.action) {
            ACTION_RING -> start(Alarm.fromJson(intent.getStringExtra(EXTRA_ALARM)!!))
            ACTION_SNOOZE -> {
                val minutes = intent.getIntExtra(EXTRA_MINUTES, SNOOZE_MINUTES)
                alarm?.let { Alarms.snooze(this, it, minutes) }
                finish()
            }
            ACTION_COMPLETE -> {
                alarm?.let(::complete)
                finish()
            }
            else -> finish()
        }
        return START_NOT_STICKY
    }

    private fun start(alarm: Alarm) {
        val notification = Ringing.notification(this, alarm)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                Ringing.NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK,
            )
        } else {
            startForeground(Ringing.NOTIFICATION_ID, notification)
        }
        // Dois alarmes juntos: o mais novo assume e o outro fica avisado.
        ringing?.takeIf { it.id != alarm.id }?.let { Ringing.showMissed(this, it) }
        ringing = alarm
        onChange?.invoke()

        handler.removeCallbacksAndMessages(null)
        handler.postDelayed({
            ringing?.let { Ringing.showMissed(this, it) }
            finish()
        }, RING_LIMIT)
        if (player == null) {
            keepAwake()
            play()
            vibrate()
        }
    }

    private fun keepAwake() {
        val power = getSystemService(Context.POWER_SERVICE) as PowerManager
        wakeLock = power.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "cadence:alarm")
            .apply { acquire(RING_LIMIT + 10_000) }
    }

    private fun play() {
        // Numa ligação, avisa baixo em vez de estourar no ouvido.
        val inCall = audio.mode != AudioManager.MODE_NORMAL
        if (!inCall) raiseVolume()
        val uris = listOfNotNull(
            RingtoneManager.getActualDefaultRingtoneUri(this, RingtoneManager.TYPE_ALARM),
            RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM),
            RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE),
            RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION),
        )
        player = uris.firstNotNullOfOrNull(::prepare)?.apply {
            if (inCall) {
                setVolume(0.1f, 0.1f)
            } else {
                fadeIn(this, 0)
            }
            start()
        }
        if (player == null) Log.w("CadenceAlarm", "Nenhum som de alarme disponível")
    }

    private fun prepare(uri: Uri): MediaPlayer? {
        val player = MediaPlayer()
        return try {
            player.setAudioAttributes(sound)
            player.setDataSource(this, uri)
            player.isLooping = true
            player.prepare()
            player
        } catch (e: Exception) {
            Log.w("CadenceAlarm", "Som indisponível: $uri", e)
            player.release()
            null
        }
    }

    /** Começa mais baixo e chega ao máximo em poucos segundos. */
    private fun fadeIn(target: MediaPlayer, step: Int) {
        val level = 0.3f + 0.7f * step / FADE_STEPS
        target.setVolume(level, level)
        if (step == FADE_STEPS) return
        handler.postDelayed({ if (player === target) fadeIn(target, step + 1) }, FADE_EVERY)
    }

    private fun raiseVolume() {
        val stream = AudioManager.STREAM_ALARM
        restoreVolume()
        val current = audio.getStreamVolume(stream)
        val loud = ceil(audio.getStreamMaxVolume(stream) * LOUD).toInt()
        if (current >= loud) return
        try {
            audio.setStreamVolume(stream, loud, 0)
            volume.edit().putInt("before", current).putInt("raised", loud).commit()
        } catch (_: SecurityException) {
            // "Não perturbe" total: fica no volume que estiver.
        }
    }

    private fun restoreVolume() {
        val before = volume.getInt("before", -1)
        val raised = volume.getInt("raised", -1)
        if (before < 0) return
        volume.edit().clear().commit()
        // Mexeu no volume enquanto tocava: fica o que a pessoa escolheu.
        if (audio.getStreamVolume(AudioManager.STREAM_ALARM) != raised) return
        try {
            audio.setStreamVolume(AudioManager.STREAM_ALARM, before, 0)
        } catch (_: SecurityException) {
        }
    }

    @Suppress("DEPRECATION")
    private fun vibrate() {
        val pattern = longArrayOf(0, 600, 600)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vibrator.vibrate(VibrationEffect.createWaveform(pattern, 0), sound)
        } else {
            vibrator.vibrate(pattern, 0, sound)
        }
    }

    /**
     * "Concluir" precisa do banco, que é do Dart: usa o mesmo caminho dos botões
     * das notificações comuns (`notification_actions.dart`), que funciona com o
     * app fechado. Os nomes são do flutter_local_notifications 23.
     */
    private fun complete(alarm: Alarm) {
        val receiver = "com.dexterous.flutterlocalnotifications.ActionBroadcastReceiver"
        sendBroadcast(
            Intent("$receiver.ACTION_TAPPED")
                .setClassName(this, receiver)
                .putExtra("notificationId", alarm.id)
                .putExtra("actionId", "concluir")
                .putExtra("payload", alarm.payload),
        )
    }

    private fun finish() {
        ringing = null
        stopSelf()
    }

    override fun onDestroy() {
        ringing = null
        handler.removeCallbacksAndMessages(null)
        player?.release()
        player = null
        vibrator.cancel()
        restoreVolume()
        wakeLock?.takeIf { it.isHeld }?.release()
        onChange?.invoke()
        super.onDestroy()
    }

    companion object {
        const val ACTION_RING = "ring"
        const val ACTION_STOP = "stop"
        const val ACTION_SNOOZE = "snooze"
        const val ACTION_COMPLETE = "complete"
        const val EXTRA_MINUTES = "minutes"
        private const val EXTRA_ALARM = "alarm"

        private const val RING_LIMIT = 10 * 60_000L
        private const val LOUD = 0.85
        private const val FADE_STEPS = 10
        private const val FADE_EVERY = 700L

        /** O que está tocando agora (tudo na thread principal). */
        var ringing: Alarm? = null
            private set

        /** A tela do alarme acompanha por aqui. */
        var onChange: (() -> Unit)? = null

        fun intent(context: Context, action: String): Intent =
            Intent(context, RingService::class.java).setAction(action)

        fun ring(context: Context, alarm: Alarm) {
            val intent = intent(context, ACTION_RING).putExtra(EXTRA_ALARM, alarm.toJson())
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stopIfRinging(context: Context, id: Int) {
            if (ringing?.id == id) {
                context.stopService(Intent(context, RingService::class.java))
            }
        }
    }
}
