package com.nextinfor.mycadence

import android.app.AlarmManager
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import com.nextinfor.mycadence.widgets.WidgetStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var widgetChannel: MethodChannel? = null
    private var pendingWidgetUri: String? = null
    private var shareChannel: MethodChannel? = null
    private var pendingShare: Map<String, String?>? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        captureWidgetIntent(intent)
        captureShareIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        captureWidgetIntent(intent)
        captureShareIntent(intent)
    }

    private fun captureWidgetIntent(intent: Intent?) {
        val uri = intent?.getStringExtra(WidgetStore.EXTRA_WIDGET_URI) ?: return
        intent.removeExtra(WidgetStore.EXTRA_WIDGET_URI)
        val ch = widgetChannel
        if (ch != null) {
            ch.invokeMethod("onWidgetUri", uri)
        } else {
            pendingWidgetUri = uri
        }
    }

    private fun captureShareIntent(intent: Intent?) {
        if (intent?.action != Intent.ACTION_SEND) return
        val mime = intent.type ?: return
        if (!mime.startsWith("text/")) return
        val text = intent.getStringExtra(Intent.EXTRA_TEXT)?.trim()
        if (text.isNullOrEmpty()) return
        val subject = intent.getStringExtra(Intent.EXTRA_SUBJECT)?.trim()
        intent.removeExtra(Intent.EXTRA_TEXT)
        intent.removeExtra(Intent.EXTRA_SUBJECT)
        val payload = mapOf<String, String?>(
            "text" to text,
            "subject" to subject?.ifEmpty { null },
        )
        val ch = shareChannel
        if (ch != null) {
            ch.invokeMethod("onSharedText", payload)
        } else {
            pendingShare = payload
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.nextinfor.mycadence/alarm_permissions",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "canUseFullScreenIntent" -> {
                    result.success(canUseFullScreenIntent())
                }
                "getAlarmDiagnostics" -> {
                    result.success(readAlarmDiagnostics())
                }
                "openNotificationSettings" -> {
                    openAppNotificationSettings()
                    result.success(null)
                }
                "openChannelSettings" -> {
                    val channelId = call.argument<String>("channelId")
                    openChannelSettings(channelId)
                    result.success(null)
                }
                "openExactAlarmSettings" -> {
                    openExactAlarmSettings()
                    result.success(null)
                }
                "openBatteryOptimizationSettings" -> {
                    openBatteryOptimizationSettings()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        val homeWidgets = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.nextinfor.mycadence/home_widgets",
        )
        widgetChannel = homeWidgets
        homeWidgets.setMethodCallHandler { call, result ->
            when (call.method) {
                "updateSnapshot" -> {
                    val snapshot = call.argument<String>("snapshot")
                    if (snapshot != null) {
                        WidgetStore.saveSnapshot(applicationContext, snapshot)
                    }
                    result.success(null)
                }
                "consumeLaunchUri" -> {
                    val uri = pendingWidgetUri
                    pendingWidgetUri = null
                    result.success(uri)
                }
                else -> result.notImplemented()
            }
        }

        val share = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.nextinfor.mycadence/share_intent",
        )
        shareChannel = share
        share.setMethodCallHandler { call, result ->
            when (call.method) {
                "consumeInitialShare" -> {
                    val payload = pendingShare
                    pendingShare = null
                    result.success(payload)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun notificationManager(): NotificationManager =
        getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

    private fun canUseFullScreenIntent(): Boolean =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            notificationManager().canUseFullScreenIntent()
        } else {
            true
        }

    private fun isChannelMuted(channelId: String): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        val channel = notificationManager().getNotificationChannel(channelId) ?: return false
        return channel.importance == NotificationManager.IMPORTANCE_NONE
    }

    private fun canScheduleExactAlarms(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return true
        val am = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        return am.canScheduleExactAlarms()
    }

    private fun isIgnoringBatteryOptimizations(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        return pm.isIgnoringBatteryOptimizations(packageName)
    }

    private fun readAlarmDiagnostics(): Map<String, Boolean> {
        val nm = notificationManager()
        val notificationsEnabled =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                nm.areNotificationsEnabled()
            } else {
                true
            }
        return mapOf(
            "notificationsEnabled" to notificationsEnabled,
            "remindersChannelMuted" to isChannelMuted("lembretes"),
            "alarmsChannelMuted" to isChannelMuted("alarmes_tarefas"),
            "exactAlarmsAllowed" to canScheduleExactAlarms(),
            "fullScreenIntentAllowed" to canUseFullScreenIntent(),
            "batteryOptimizationIgnored" to isIgnoringBatteryOptimizations(),
        )
    }

    private fun startSettingsIntent(intent: Intent) {
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        if (intent.resolveActivity(packageManager) != null) {
            startActivity(intent)
        } else {
            val fallback = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.parse("package:$packageName")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(fallback)
        }
    }

    private fun openAppNotificationSettings() {
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
            }
        } else {
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.parse("package:$packageName")
            }
        }
        startSettingsIntent(intent)
    }

    private fun openChannelSettings(channelId: String?) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            channelId != null &&
            notificationManager().getNotificationChannel(channelId) != null
        ) {
            val intent = Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS).apply {
                putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                putExtra(Settings.EXTRA_CHANNEL_ID, channelId)
            }
            startSettingsIntent(intent)
        } else {
            openAppNotificationSettings()
        }
    }

    private fun openExactAlarmSettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                data = Uri.parse("package:$packageName")
            }
            startSettingsIntent(intent)
        } else {
            openAppNotificationSettings()
        }
    }

    private fun openBatteryOptimizationSettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            startSettingsIntent(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
        } else {
            val fallback = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.parse("package:$packageName")
            }
            startActivity(fallback)
        }
    }
}
