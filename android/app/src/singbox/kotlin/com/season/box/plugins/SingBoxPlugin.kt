package com.season.box.plugins

import android.content.Context
import android.os.Handler
import android.os.Looper
import com.season.box.common.Components
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/** Hands every run to sing-box from the process's start, before Dart or any run asks. */
fun restoreSingBox(context: Context) = SingBoxEngine.restore(context)

class SingBoxPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private lateinit var channel: MethodChannel
    private lateinit var context: Context
    private val main = Handler(Looper.getMainLooper())

    // libbox starts and reloads block, and one at a time keeps them in the order Dart sent them.
    private val calls: ExecutorService = Executors.newSingleThreadExecutor { task ->
        Thread(task, "sing-box-channel").apply { isDaemon = true }
    }

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "${Components.PACKAGE_NAME}/singbox")
        channel.setMethodCallHandler(this)
        // Dart attaches the Clash API once the VPN service has started sing-box, and detaches it as it stops.
        SingBoxEngine.onStatus = { status -> main.post { channel.invokeMethod("status", status) } }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        SingBoxEngine.onStatus = null
        channel.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method !in METHODS) {
            result.notImplemented()
            return
        }
        val config = call.arguments as? String
        calls.execute {
            val outcome = runCatching { handle(call.method, config) }
            main.post {
                outcome.fold(
                    onSuccess = { result.success(it) },
                    onFailure = { result.error("singbox", it.message ?: it.toString(), null) },
                )
            }
        }
    }

    private fun handle(method: String, config: String?): Any? {
        when (method) {
            "checkConfig" -> return SingBoxEngine.check(context, config.orEmpty())
            "start" -> SingBoxEngine.select(context, config.required())
            "reload" -> SingBoxEngine.reload(config.required())
            "stop" -> SingBoxEngine.stop()
        }
        return SingBoxEngine.status()
    }

    private fun String?.required(): String =
        this?.takeIf { it.isNotBlank() } ?: throw IllegalArgumentException("sing-box 配置为空")

    private companion object {
        val METHODS = setOf("checkConfig", "start", "reload", "stop", "status")
    }
}
