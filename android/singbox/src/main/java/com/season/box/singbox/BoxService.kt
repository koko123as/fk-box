package com.season.box.singbox

import android.Manifest
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.os.Build
import android.os.PowerManager
import android.util.Log
import com.season.box.common.SfaSettings
import io.nekohasekai.libbox.CommandServer
import io.nekohasekai.libbox.CommandServerHandler
import io.nekohasekai.libbox.Libbox
import io.nekohasekai.libbox.OverrideOptions
import io.nekohasekai.libbox.SetupOptions
import io.nekohasekai.libbox.SystemProxyStatus
import org.json.JSONObject
import java.io.File
import java.util.Locale

/**
 * Runs one sing-box instance from a JSON config through libbox's [CommandServer], in the order SFA's
 * `BoxService` starts, reloads and stops it; the Clash API and the command socket it serves are what the
 * app talks to once it is wired in.
 */
class BoxService(
    private val context: Context,
    private val platform: LibboxPlatform,
) : CommandServerHandler {
    private var server: CommandServer? = null
    private var logs: SingBoxLogs? = null
    private var traffic: SingBoxTraffic? = null
    private var receiverRegistered = false

    @Volatile
    var onStopRequested: (() -> Unit)? = null

    @Volatile
    var onReloadRequested: (() -> Unit)? = null

    /** The rates sing-box measures while it runs, for a notification that shows them; null once it stops. */
    @Volatile
    var onTraffic: ((Pair<Long, Long>?) -> Unit)? = null

    /** Each batch of sing-box's own log lines while it runs. */
    @Volatile
    var onLog: ((List<SingBoxLogLine>) -> Unit)? = null

    val isRunning: Boolean
        @Synchronized get() = server != null

    private val receiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            when (intent.action) {
                Intent.ACTION_SCREEN_ON, Intent.ACTION_SCREEN_OFF -> {
                    val on = intent.action == Intent.ACTION_SCREEN_ON
                    Thread({ synchronized(this@BoxService) { if (server != null) screenChanged(on) } }, "sing-box-screen")
                        .start()
                    return
                }
                PowerManager.ACTION_DEVICE_IDLE_MODE_CHANGED -> {}
                else -> return
            }
            val idle = context.getSystemService(PowerManager::class.java)?.isDeviceIdleMode ?: return
            Thread({
                synchronized(this@BoxService) {
                    val current = server ?: return@synchronized
                    if (idle) current.pause() else current.wake()
                }
            }, "sing-box-idle").start()
        }
    }

    @Synchronized
    fun start(config: String, options: OverrideOptions = OverrideOptions()) {
        registerReceiver()
        val current = server ?: try {
            setup(context)
            startCommandServer()
        } catch (e: Exception) {
            Log.e(TAG, "start command server: ${e.message}", e)
            stop()
            throw e
        }
        platform.networkMonitor.start()
        try {
            current.startOrReloadService(config, options)
        } catch (e: Exception) {
            Log.e(TAG, "create service: ${e.message}", e)
            stop()
            throw e
        }
        try {
            requireWifiState(current)
        } catch (e: Exception) {
            Log.e(TAG, "start service: ${e.message}", e)
            stop()
            throw e
        }
        subscribeLogs()
        subscribeTraffic()
    }

    @Synchronized
    fun reload(config: String, options: OverrideOptions = OverrideOptions()) {
        val current = server ?: error("sing-box is not running")
        try {
            current.startOrReloadService(config, options)
            requireWifiState(current)
        } catch (e: Exception) {
            Log.e(TAG, "reload service: ${e.message}", e)
            throw e
        }
        subscribeTraffic()
    }

    @Synchronized
    fun stop() {
        unregisterReceiver()
        logs?.disconnect()
        logs = null
        traffic?.disconnect()
        traffic = null
        platform.closeTun()
        platform.networkMonitor.stop()
        val current = server ?: return
        server = null
        runCatching { current.closeService() }
            .onFailure { current.setError("android: close service: ${it.message}") }
        current.close()
        Libbox.discardPowerReportDraft()
    }

    private fun startCommandServer(): CommandServer {
        Libbox.promoteOOMDraft()
        Libbox.discardPowerReportDraft()
        return CommandServer(this, platform).also {
            it.start()
            server = it
        }
    }

    /** A config that reads the Wi-Fi network needs the location permission to read it, as SFA asks for it. */
    private fun requireWifiState(current: CommandServer) {
        if (!current.needWIFIState()) return
        val permission = if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            Manifest.permission.ACCESS_FINE_LOCATION
        } else {
            Manifest.permission.ACCESS_BACKGROUND_LOCATION
        }
        if (context.checkSelfPermission(permission) != PackageManager.PERMISSION_GRANTED) {
            error("android: the config reads the Wi-Fi network, which needs the $permission permission")
        }
    }

    private fun subscribeLogs() {
        logs?.disconnect()
        logs = SingBoxLogs(toLogcat = !debuggable(context)) { lines -> onLog?.invoke(lines) }.also {
            runCatching { it.connect() }.onFailure { error -> Log.w(TAG, "subscribe log: ${error.message}") }
        }
    }

    /** SFA's `ServiceNotification`: the status subscription follows the screen, so a dark one costs nothing. */
    private fun screenChanged(on: Boolean) {
        if (on) {
            subscribeTraffic()
        } else {
            traffic?.disconnect()
            traffic = null
        }
    }

    private fun subscribeTraffic() {
        traffic?.disconnect()
        traffic = null
        if (!SfaSettings.dynamicNotification) {
            onTraffic?.invoke(null)
            return
        }
        traffic = SingBoxTraffic { up, down -> onTraffic?.invoke(up to down) }.also {
            runCatching { it.connect() }.onFailure { error -> Log.w(TAG, "subscribe status: ${error.message}") }
        }
    }

    private fun registerReceiver() {
        if (receiverRegistered) return
        val filter = IntentFilter(PowerManager.ACTION_DEVICE_IDLE_MODE_CHANGED).apply {
            addAction(Intent.ACTION_SCREEN_ON)
            addAction(Intent.ACTION_SCREEN_OFF)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            context.registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            context.registerReceiver(receiver, filter)
        }
        receiverRegistered = true
    }

    private fun unregisterReceiver() {
        if (!receiverRegistered) return
        receiverRegistered = false
        runCatching { context.unregisterReceiver(receiver) }
    }

    override fun serviceStop() {
        onStopRequested?.invoke()
    }

    override fun serviceReload() {
        onReloadRequested?.invoke()
    }

    override fun getSystemProxyStatus(): SystemProxyStatus = SystemProxyStatus().also {
        it.available = platform.systemProxyAvailable
        it.enabled = platform.systemProxyEnabled
    }

    override fun setSystemProxyEnabled(isEnabled: Boolean) {
        SfaSettings.systemProxyEnabled = isEnabled
        onReloadRequested?.invoke()
    }

    override fun triggerNativeCrash() {
        Thread {
            Thread.sleep(200)
            throw RuntimeException("debug native crash")
        }.start()
    }

    override fun writeDebugMessage(message: String?) {
        Log.d(TAG, message.orEmpty())
    }

    override fun connectSSHAgent(): Int = -1

    companion object {
        private const val TAG = "sing-box"
        private var setupDone = false

        private fun debuggable(context: Context): Boolean =
            (context.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0

        /** SFA's `Bugs.fixAndroidStack`: https://github.com/golang/go/issues/68760 */
        private fun fixAndroidStack(debug: Boolean): Boolean =
            debug || Build.VERSION.SDK_INT in Build.VERSION_CODES.N..Build.VERSION_CODES.N_MR1 ||
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.P

        @Synchronized
        fun setup(context: Context) {
            if (setupDone) return
            runCatching { Libbox.setLocale(Locale.getDefault().toLanguageTag()) }
                .onFailure { Log.d(TAG, "set locale: ${it.message}") }
            Libbox.setup(setupOptions(context))
            setupDone = true
        }

        /** SFA's `reloadSetupOptions`: the memory limit takes effect without a restart. */
        @Synchronized
        fun reloadSetup(context: Context) {
            if (!setupDone) return
            Libbox.reloadSetupOptions(setupOptions(context))
        }

        private fun setupOptions(context: Context): SetupOptions {
            val base = context.filesDir.apply { mkdirs() }
            val working = context.getExternalFilesDir(null) ?: File(base, "sing-box")
            val temp = context.cacheDir.apply { mkdirs() }
            working.mkdirs()
            val debug = debuggable(context)
            @Suppress("DEPRECATION")
            val app = context.packageManager.getPackageInfo(context.packageName, 0)
            @Suppress("DEPRECATION")
            val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                app.longVersionCode
            } else {
                app.versionCode.toLong()
            }
            return SetupOptions().also {
                it.basePath = base.path
                it.workingPath = working.path
                it.tempPath = temp.path
                it.fixAndroidStack = fixAndroidStack(debug)
                it.logMaxLines = 3000
                it.debug = debug
                it.crashReportSource = "Application"
                it.appVersion = versionCode.toString()
                it.appMarketingVersion = app.versionName.orEmpty()
                it.oomKillerEnabled = SfaSettings.oomKillerEnabled
                it.oomKillerDisabled = SfaSettings.oomKillerDisabled
                it.oomMemoryLimit = SfaSettings.oomMemoryLimitMb * 1024L * 1024L
                it.powerReportEnabled = false
                it.platformMetadata = JSONObject().apply {
                    put("os", "Android " + Build.VERSION.RELEASE)
                    put("sdk", Build.VERSION.SDK_INT)
                    put("manufacturer", Build.MANUFACTURER)
                    put("model", Build.MODEL)
                }.toString()
            }
        }
    }
}
