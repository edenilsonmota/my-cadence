package com.nextinfor.cadence_alarm

import android.content.Context
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class CadenceAlarmPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private lateinit var channel: MethodChannel
    private lateinit var context: Context

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "com.nextinfor.mycadence/alarm")
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "schedule" -> {
                val alarm = Alarm(
                    id = call.argument<Int>("id")!!,
                    time = call.argument<Number>("time")!!.toLong(),
                    title = call.argument<String>("title")!!,
                    body = call.argument<String>("body")!!,
                    payload = call.argument<String>("payload")!!,
                    lang = call.argument<String>("lang")!!,
                    nag = call.argument<Boolean>("nag")!!,
                )
                RingService.stopIfRinging(context, alarm.id)
                Alarms.schedule(context, alarm)
                result.success(null)
            }
            "cancel" -> {
                val id = call.argument<Int>("id")!!
                RingService.stopIfRinging(context, id)
                Alarms.cancel(context, id)
                result.success(null)
            }
            "setAccent" -> {
                RingLook.saveAccent(context, call.argument<Number>("color")!!.toInt())
                result.success(null)
            }
            "pendingIds" -> result.success(Alarms.all(context).map { it.id })
            else -> result.notImplemented()
        }
    }
}
