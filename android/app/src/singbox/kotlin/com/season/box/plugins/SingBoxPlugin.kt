package com.season.box.plugins

import android.content.Context
import android.os.Handler
import android.os.Looper
import com.season.box.common.Components
import com.season.box.singbox.BoxService
import com.season.box.singbox.SingBoxCallException
import com.season.box.singbox.SingBoxLogLine
import com.season.box.singbox.TailscaleCommands
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.nekohasekai.libbox.Libbox
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/** Hands every run to sing-box from the process's start, before Dart or any run asks. */
fun restoreSingBox(context: Context) = SingBoxEngine.restore(context)

fun reloadSingBoxSetup(context: Context) = BoxService.reloadSetup(context)

/** Runs the current config again, so options sing-box reads only at start take effect now; false when none runs. */
fun reloadSingBoxRun(): Boolean = SingBoxEngine.reloadRunning()

/** SFA's dashboard reads it over a standalone command client: null while sing-box is not running. */
fun singBoxSystemProxyStatus(): Map<String, Boolean>? {
    if (!SingBoxEngine.running) return null
    val status = Libbox.newStandaloneCommandClient().systemProxyStatus
    return mapOf("available" to status.available, "enabled" to status.enabled)
}

fun setSingBoxSystemProxyEnabled(enabled: Boolean) {
    Libbox.newStandaloneCommandClient().setSystemProxyEnabled(enabled)
}

/** An SFA `.bpf` profile, read as SFA's `BoxProfiles.decode` reads it: local and remote profiles only. */
fun decodeSingBoxProfile(data: ByteArray): Map<String, Any?> {
    val profile = Libbox.decodeProfileContent(data)
    val type = when (profile.type) {
        Libbox.ProfileTypeLocal -> "local"
        Libbox.ProfileTypeRemote -> "remote"
        else -> throw IllegalArgumentException("unsupported profile type ${profile.type}")
    }
    return mapOf(
        "name" to profile.name,
        "type" to type,
        "config" to profile.config,
        "url" to if (type == "remote") profile.remotePath else null,
    )
}

class SingBoxPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private lateinit var channel: MethodChannel
    private lateinit var tailscale: EventChannel
    private lateinit var context: Context
    @Volatile
    private var tailscaleWatch: AutoCloseable? = null
    private val main = Handler(Looper.getMainLooper())

    // libbox starts and reloads block, and one at a time keeps them in the order Dart sent them.
    private val calls: ExecutorService = Executors.newSingleThreadExecutor { task ->
        Thread(task, "sing-box-channel").apply { isDaemon = true }
    }

    // A ping waits for its answer, so Tailscale calls keep off the start and reload queue.
    private val tailscaleCalls: ExecutorService = Executors.newSingleThreadExecutor { task ->
        Thread(task, "sing-box-tailscale").apply { isDaemon = true }
    }

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "${Components.PACKAGE_NAME}/singbox")
        channel.setMethodCallHandler(this)
        tailscale = EventChannel(binding.binaryMessenger, "${Components.PACKAGE_NAME}/singbox/tailscale")
        tailscale.setStreamHandler(TailscaleStream())
        // Dart attaches the Clash API once the VPN service has started sing-box, and detaches it as it stops.
        SingBoxEngine.onStatus = onStatus
        SingBoxEngine.onLog = onLog
    }

    private val onStatus: (Map<String, Boolean>) -> Unit = { status ->
        main.post { channel.invokeMethod("status", status) }
    }

    // Logcat has every line; the app log takes warnings and errors, as the Clash API feeds the logs page the rest.
    private val onLog: (List<SingBoxLogLine>) -> Unit = { lines ->
        val notable = lines.filter { it.isWarning }
            .map { mapOf("level" to it.level, "message" to it.message) }
        if (notable.isNotEmpty()) main.post { channel.invokeMethod("log", notable) }
    }

    // An engine torn down after a newer one attached, as a task swiped away and reopened can, keeps the newer one's.
    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        if (SingBoxEngine.onStatus === onStatus) SingBoxEngine.onStatus = null
        if (SingBoxEngine.onLog === onLog) SingBoxEngine.onLog = null
        channel.setMethodCallHandler(null)
        tailscale.setStreamHandler(null)
        tailscaleCalls.execute { closeTailscaleWatch() }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method in TAILSCALE_METHODS) {
            tailscaleCalls.execute { answer(result, runCatching { tailscaleCall(call) }) }
            return
        }
        if (call.method !in METHODS) {
            result.notImplemented()
            return
        }
        val config = call.arguments as? String
        calls.execute {
            answer(result, runCatching { handle(call.method, config) })
        }
    }

    private fun answer(result: MethodChannel.Result, outcome: Result<Any?>) {
        main.post {
            outcome.fold(
                onSuccess = { result.success(it) },
                onFailure = {
                    val code = (it as? SingBoxCallException)?.code ?: "singbox"
                    result.error(code, it.message ?: it.toString(), null)
                },
            )
        }
    }

    private fun tailscaleCall(call: MethodCall): Any? {
        val endpoint = call.argument<String>("endpoint").orEmpty()
        when (call.method) {
            "tailscaleExitNode" -> TailscaleCommands.setExitNode(endpoint, call.argument<String>("peer").orEmpty())
            "tailscaleLogout" -> TailscaleCommands.logout(endpoint)
            "tailscalePing" -> return TailscaleCommands.ping(
                endpoint,
                call.argument<String>("address").orEmpty(),
                call.argument<Number>("timeoutMs")?.toLong() ?: PING_TIMEOUT_MS,
            )
        }
        return null
    }

    private fun closeTailscaleWatch() {
        tailscaleWatch?.let { runCatching { it.close() } }
        tailscaleWatch = null
    }

    /** One subscription per listen; sing-box's own errors end the stream so Dart can listen again. */
    private inner class TailscaleStream : EventChannel.StreamHandler {
        override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
            tailscaleCalls.execute {
                closeTailscaleWatch()
                runCatching {
                    BoxService.setup(context)
                    TailscaleCommands.subscribe(
                        update = { endpoints -> main.post { events.success(endpoints) } },
                        fail = { message -> main.post { events.error("tailscale", message, null) } },
                    )
                }.fold(
                    onSuccess = { tailscaleWatch = it },
                    onFailure = { main.post { events.error("tailscale", it.message ?: it.toString(), null) } },
                )
            }
        }

        override fun onCancel(arguments: Any?) {
            tailscaleCalls.execute { closeTailscaleWatch() }
        }
    }

    private fun handle(method: String, config: String?): Any? {
        when (method) {
            "checkConfig" -> return SingBoxEngine.check(context, config.orEmpty())
            "start" -> SingBoxEngine.select(context, config.required())
            "reload" -> SingBoxEngine.reload(config.required())
            "stop" -> SingBoxEngine.stop()
            "runningConfig" -> return SingBoxEngine.runningConfig()
        }
        return SingBoxEngine.status()
    }

    private fun String?.required(): String =
        this?.takeIf { it.isNotBlank() } ?: throw SingBoxCallException("config_empty")

    private companion object {
        val METHODS = setOf("checkConfig", "start", "reload", "stop", "status", "runningConfig")
        val TAILSCALE_METHODS = setOf("tailscaleExitNode", "tailscaleLogout", "tailscalePing")
        const val PING_TIMEOUT_MS = 5000L
    }
}
