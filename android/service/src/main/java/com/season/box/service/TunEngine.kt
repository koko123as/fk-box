package com.season.box.service

import android.app.Service
import com.season.box.service.models.VpnOptions
import android.net.VpnService as SystemVpnService

/** Carries a run's traffic: through a TUN it opens with the VPN service, or as a proxy alone. */
interface TunEngine {
    /** [failed] ends the run, with the engine's own words for why when it has them. */
    fun open(service: SystemVpnService, options: VpnOptions, failed: (String?) -> Unit): Tunnel

    /** A run with the VPN off: no TUN, only the engine's own proxy inbound. */
    fun openProxy(service: Service, options: VpnOptions, failed: (String?) -> Unit): Tunnel
}

object TunEngines {
    /** Null in a build without sing-box, which then has nothing to run. */
    @Volatile
    var selected: TunEngine? = null

    fun require(): TunEngine = selected ?: error("This build has no proxy core")
}
