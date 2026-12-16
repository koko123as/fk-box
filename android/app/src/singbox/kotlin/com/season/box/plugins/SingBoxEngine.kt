package com.season.box.plugins

import android.content.Context
import com.season.box.common.R as CommonR
import com.season.box.service.TunEngine
import com.season.box.service.TunEngines
import com.season.box.service.Tunnel
import com.season.box.service.models.VpnOptions
import com.season.box.singbox.BoxService
import com.season.box.singbox.LibboxPlatform
import io.nekohasekai.libbox.Libbox
import android.net.VpnService as SystemVpnService

/** Once selected, the VPN service's next run starts sing-box from [config] instead of Concord. */
object SingBoxEngine : TunEngine {
    private var config: String? = null
    private var box: BoxService? = null

    val selected: Boolean
        get() = TunEngines.selected === this

    val running: Boolean
        @Synchronized get() = box?.isRunning == true

    /** Told the status each time sing-box starts or stops with the VPN service. */
    @Volatile
    var onStatus: ((Map<String, Boolean>) -> Unit)? = null

    /** Null when libbox accepts [config]. */
    fun check(context: Context, config: String): String? {
        BoxService.setup(context)
        return try {
            Libbox.checkConfig(config)
            null
        } catch (e: Exception) {
            checkFailure(e.message)
        }
    }

    @Synchronized
    fun select(config: String) {
        this.config = config
        TunEngines.selected = this
        box?.reload(config)
    }

    @Synchronized
    fun reload(config: String) {
        val current = box ?: throw IllegalStateException(NOT_RUNNING)
        current.reload(config)
        this.config = config
    }

    /** Stops sing-box and hands the next run back to Concord; the VPN service stops itself. */
    fun stop() {
        synchronized(this) {
            if (TunEngines.selected === this) TunEngines.selected = null
            config = null
            box?.stop()
            box = null
        }
        report()
    }

    fun status(): Map<String, Boolean> = singBoxStatus(available = true, selected = selected, running = running)

    private fun report() {
        onStatus?.invoke(status())
    }

    override fun open(service: SystemVpnService, options: VpnOptions): Tunnel = object : Tunnel {
        override fun attach() = start(service)

        override fun discard() {}

        override fun detach() = release()
    }

    private fun start(service: SystemVpnService) {
        synchronized(this) {
            val current = config ?: error("sing-box has no config to run")
            box?.stop()
            box = null
            val platform = LibboxPlatform(service, service.getString(CommonR.string.app_name))
            val next = BoxService(service, platform)
            next.start(current)
            box = next
        }
        report()
    }

    private fun release() {
        synchronized(this) {
            box?.stop()
            box = null
        }
        report()
    }

    private const val NOT_RUNNING = "sing-box 未运行"
}
