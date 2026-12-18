package com.season.box.plugins

import android.app.Service
import android.content.Context
import android.util.Log
import com.season.box.common.R as CommonR
import com.season.box.common.SfaSettings
import com.season.box.packages.ManagedPackages
import com.season.box.service.ServiceConfig
import com.season.box.service.TunEngine
import com.season.box.service.TunEngines
import com.season.box.service.Tunnel
import com.season.box.service.models.Traffic
import com.season.box.service.models.VpnOptions
import com.season.box.singbox.BoxService
import com.season.box.singbox.LibboxPlatform
import com.season.box.singbox.SingBoxCallException
import com.season.box.singbox.SingBoxLogLine
import com.season.box.singbox.StringArray
import io.nekohasekai.libbox.Libbox
import io.nekohasekai.libbox.OverrideOptions
import java.io.File
import android.net.VpnService as SystemVpnService

/**
 * The engine every run takes: sing-box is the only core. It keeps the last config libbox accepted in the app's
 * files, so a run the system starts after the process restarted (boot, the quick settings tile, always-on
 * VPN) runs sing-box from it too.
 */
object SingBoxEngine : TunEngine {
    private const val TAG = "sing-box"
    private const val CONFIG_FILE = "mewbox-run.json"

    private var config: String? = null
    private var stored: File? = null
    private var attached: Attached? = null
    private val reports = StatusReports()

    private class Attached(
        val box: BoxService,
        val options: VpnOptions,
        val ownPackage: String,
        val fail: (String?) -> Unit,
    )

    val selected: Boolean
        get() = TunEngines.selected === this

    val running: Boolean
        @Synchronized get() = attached?.box?.isRunning == true

    /** Told the status each time sing-box starts or stops with the VPN service. */
    @Volatile
    var onStatus: ((Map<String, Boolean>) -> Unit)? = null

    @Volatile
    var onLog: ((List<SingBoxLogLine>) -> Unit)? = null

    /** Takes every run from the start, with the config the last run left. */
    @Synchronized
    fun restore(context: Context) {
        val file = File(File(context.filesDir, TAG), CONFIG_FILE)
        stored = file
        if (config == null) {
            config = runCatching { file.takeIf { it.isFile }?.readText() }
                .onFailure { Log.w(TAG, "unable to read the stored config", it) }
                .getOrNull()
                ?.takeIf { it.isNotBlank() }
        }
        TunEngines.selected = this
        ManagedPackages.watch(context) { reloadIfRunning() }
    }

    /** Null when libbox accepts [config]. */
    fun check(context: Context, config: String): String? {
        BoxService.setup(context)
        return refusal(config)
    }

    fun select(context: Context, config: String) {
        BoxService.setup(context)
        take(config) {
            if (stored == null) restore(context)
            TunEngines.selected = this
            attached
        }
    }

    fun reload(config: String) = take(config) { attached ?: throw SingBoxCallException("not_running") }

    /** Dart has no config left to run, so the run sing-box carries ends and takes the VPN service with it. */
    fun stop() {
        synchronized(this) { attached?.let { fail(it, null) } }
        report()
    }

    /** Runs the current config again, so options sing-box reads at start take effect now. */
    fun reloadIfRunning() {
        runCatching { reloadRunning() }.onFailure { Log.w(TAG, "reload: ${it.message}") }
    }

    /** As [reloadIfRunning], but a reload that fails throws; false when nothing runs. */
    fun reloadRunning(): Boolean {
        val current = synchronized(this) { config.takeIf { attached != null } } ?: return false
        reload(current)
        return true
    }

    fun status(): Map<String, Boolean> = singBoxStatus(available = true, selected = selected, running = running)

    /**
     * The config the running sing-box took, Clash API controller and secret included, so a Flutter engine attached
     * after the one that started the run reaches it; null while none runs.
     */
    @Synchronized
    fun runningConfig(): String? = config.takeIf { attached?.box?.isRunning == true }

    private fun forRun(config: String): String = attached?.let { SingBoxRunConfig.of(config, it.options) } ?: config

    private fun overrides(options: VpnOptions, ownPackage: String): OverrideOptions {
        // SFA's `getEffectivePerAppProxyList`: managed mode replaces the app list of a per-app proxy that is on.
        val packages = if (options.enable && options.accessControlProps.enable && SfaSettings.perAppManagedMode) {
            SingBoxRunConfig.Packages(emptyList(), (SfaSettings.perAppManagedList - ownPackage).sorted())
        } else {
            SingBoxRunConfig.packages(options, ownPackage)
        }
        return OverrideOptions().also {
            it.autoRedirect = SfaSettings.autoRedirect
            if (packages.include.isNotEmpty()) it.includePackage = StringArray(packages.include)
            if (packages.exclude.isNotEmpty()) it.excludePackage = StringArray(packages.exclude)
        }
    }

    private fun refusal(config: String): String? = try {
        Libbox.checkConfig(config)
        null
    } catch (e: Exception) {
        checkFailure(e.message)
    }

    private fun take(config: String, carried: () -> Attached?) {
        var ended = false
        try {
            synchronized(this) {
                val run = carried()?.let { current ->
                    object : CarriedRun {
                        override fun reload(config: String) =
                            current.box.reload(forRun(config), overrides(current.options, current.ownPackage))

                        override fun fail(reason: String?) {
                            ended = true
                            this@SingBoxEngine.fail(current, reason)
                        }
                    }
                }
                takeConfig(config, run, ::refusal) { taken ->
                    this.config = taken
                    store(taken)
                }
            }
        } finally {
            if (ended) report()
        }
    }

    private fun fail(current: Attached, reason: String?) {
        current.box.stop()
        ServiceConfig.updateTraffic(null)
        if (attached === current) attached = null
        current.fail(reason)
    }

    /** What sing-box asks of its own service over the command socket, as SFA's `serviceStop` and `serviceReload`. */
    private fun wire(box: BoxService) {
        box.onLog = { lines -> onLog?.invoke(lines) }
        box.onTraffic = { rates -> ServiceConfig.updateTraffic(rates?.let { (up, down) -> Traffic(up = up, down = down) }) }
        box.onStopRequested = {
            Thread {
                synchronized(this) { attached?.takeIf { it.box === box }?.let { fail(it, null) } }
                report()
            }.start()
        }
        box.onReloadRequested = {
            synchronized(this) { config }?.let { reload(it) }
        }
    }

    private fun store(config: String) {
        val file = stored ?: return
        runCatching {
            file.parentFile?.mkdirs()
            val next = File(file.parentFile, "$CONFIG_FILE.tmp")
            next.writeText(config)
            if (!next.renameTo(file)) {
                file.writeText(config)
                next.delete()
            }
        }.onFailure { Log.w(TAG, "unable to store the config", it) }
    }

    private fun report() {
        val (tag, status) = synchronized(this) { reports.tag() to status() }
        val listener = onStatus
        // Only the newest report is told, and lastRunning follows the same order.
        reports.tell(tag, status) { current ->
            runCatching { SfaSettings.lastRunning = current["running"] == true }
            listener?.invoke(current)
        }
    }

    override fun open(service: SystemVpnService, options: VpnOptions, failed: (String?) -> Unit): Tunnel =
        tunnel(service, options, failed)

    override fun openProxy(service: Service, options: VpnOptions, failed: (String?) -> Unit): Tunnel =
        tunnel(service, options, failed)

    private fun tunnel(service: Service, options: VpnOptions, failed: (String?) -> Unit): Tunnel = object : Tunnel {
        private var own: BoxService? = null

        override fun attach() {
            own = start(service, options, failed)
        }

        override fun discard() {}

        override fun detach() {
            own?.let(::release)
        }
    }

    private fun start(service: Service, options: VpnOptions, failed: (String?) -> Unit): BoxService {
        val next = synchronized(this) {
            val current = config ?: error("sing-box has no config to run")
            attached?.box?.stop()
            attached = null
            val platform = LibboxPlatform(service, service.getString(CommonR.string.app_name))
            BoxService(service, platform).also {
                wire(it)
                it.start(SingBoxRunConfig.of(current, options), overrides(options, service.packageName))
                attached = Attached(it, options, service.packageName, failed)
            }
        }
        report()
        return next
    }

    /** A run ended late, after a newer one took sing-box over, leaves the newer one running. */
    private fun release(own: BoxService) {
        synchronized(this) {
            own.stop()
            ServiceConfig.updateTraffic(null)
            if (attached?.box !== own) return
            attached = null
        }
        report()
    }
}
