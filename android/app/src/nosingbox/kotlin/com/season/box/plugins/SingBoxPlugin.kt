package com.season.box.plugins

import android.content.Context
import com.season.box.common.Components
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** A build without libbox has no sing-box to hand runs to, so it has no proxy core. */
@Suppress("UNUSED_PARAMETER")
fun restoreSingBox(context: Context) {}

@Suppress("UNUSED_PARAMETER")
fun reloadSingBoxSetup(context: Context) {}

fun reloadSingBoxRun(): Boolean = false

fun singBoxSystemProxyStatus(): Map<String, Boolean>? = null

@Suppress("UNUSED_PARAMETER")
fun setSingBoxSystemProxyEnabled(enabled: Boolean): Unit = error("this build has no sing-box core")

@Suppress("UNUSED_PARAMETER")
fun decodeSingBoxProfile(data: ByteArray): Map<String, Any?> = error("this build has no sing-box core")

class SingBoxPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private lateinit var channel: MethodChannel

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(binding.binaryMessenger, "${Components.PACKAGE_NAME}/singbox")
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "status", "stop" -> result.success(singBoxStatus(available = false, selected = false, running = false))

            "runningConfig" -> result.success(null)

            else -> result.error("unavailable", "this build has no sing-box core", null)
        }
    }
}
