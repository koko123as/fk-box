package com.season.box.service

import android.app.Service
import com.season.box.service.models.VpnOptions
import android.net.VpnService as SystemVpnService

/** Carries a run's traffic in place of Concord: through a TUN it opens with the VPN service, or as a proxy alone. */
interface TunEngine {
    fun open(service: SystemVpnService, options: VpnOptions): Tunnel

    /** A run with the VPN off: no TUN, only the engine's own proxy inbound. */
    fun openProxy(service: Service, options: VpnOptions): Tunnel
}

object TunEngines {
    /** Null runs Concord. */
    @Volatile
    var selected: TunEngine? = null

    /** False while another engine carries the run: Concord then neither listens nor sets up. */
    val concordCarries: Boolean
        get() = selected == null
}
