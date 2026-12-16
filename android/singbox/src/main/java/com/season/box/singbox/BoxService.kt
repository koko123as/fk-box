package com.season.box.singbox

import android.content.Context
import android.os.Build
import android.util.Log
import io.nekohasekai.libbox.CommandServer
import io.nekohasekai.libbox.CommandServerHandler
import io.nekohasekai.libbox.Libbox
import io.nekohasekai.libbox.OverrideOptions
import io.nekohasekai.libbox.SetupOptions
import io.nekohasekai.libbox.SystemProxyStatus
import java.io.File

/**
 * Runs one sing-box instance from a JSON config through libbox's [CommandServer]; the Clash API and
 * the command socket it serves are what the app talks to once it is wired in.
 */
class BoxService(
    private val context: Context,
    private val platform: LibboxPlatform,
) : CommandServerHandler {
    private var server: CommandServer? = null

    @Volatile
    var onStopRequested: (() -> Unit)? = null

    @Volatile
    var onReloadRequested: (() -> Unit)? = null

    val isRunning: Boolean
        @Synchronized get() = server != null

    @Synchronized
    fun start(config: String, options: OverrideOptions = OverrideOptions()) {
        setup(context)
        val current = server ?: CommandServer(this, platform).also {
            it.start()
            server = it
        }
        try {
            current.startOrReloadService(config, options)
        } catch (e: Exception) {
            stop()
            throw e
        }
    }

    @Synchronized
    fun reload(config: String, options: OverrideOptions = OverrideOptions()) {
        val current = server ?: error("sing-box is not running")
        current.startOrReloadService(config, options)
    }

    @Synchronized
    fun stop() {
        val current = server ?: return
        server = null
        try {
            runCatching { current.closeService() }.onFailure { Log.w(TAG, "close service", it) }
            current.close()
        } finally {
            platform.closeTun()
        }
    }

    override fun serviceStop() {
        onStopRequested?.invoke()
    }

    override fun serviceReload() {
        onReloadRequested?.invoke()
    }

    override fun getSystemProxyStatus(): SystemProxyStatus = SystemProxyStatus()

    override fun setSystemProxyEnabled(isEnabled: Boolean) {
    }

    override fun triggerNativeCrash() {
    }

    override fun writeDebugMessage(message: String?) {
        Log.d(TAG, message.orEmpty())
    }

    override fun connectSSHAgent(): Int = -1

    companion object {
        private const val TAG = "sing-box"
        private var setupDone = false

        @Synchronized
        fun setup(context: Context, debug: Boolean = false) {
            if (setupDone) return
            val working = File(context.filesDir, "sing-box").apply { mkdirs() }
            val temp = File(context.cacheDir, "sing-box").apply { mkdirs() }
            Libbox.setup(
                SetupOptions().also {
                    it.basePath = working.path
                    it.workingPath = working.path
                    it.tempPath = temp.path
                    it.fixAndroidStack = debug || Build.VERSION.SDK_INT <= Build.VERSION_CODES.N_MR1
                    it.logMaxLines = 3000
                    it.debug = debug
                },
            )
            setupDone = true
        }
    }
}
