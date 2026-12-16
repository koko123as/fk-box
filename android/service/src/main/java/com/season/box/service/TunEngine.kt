package com.season.box.service

import com.season.box.service.models.VpnOptions
import android.net.VpnService as SystemVpnService

/** Carries a run's traffic in place of Concord; it opens its own TUN through the service. */
fun interface TunEngine {
    fun open(service: SystemVpnService, options: VpnOptions): Tunnel
}

object TunEngines {
    /** Null runs Concord. */
    @Volatile
    var selected: TunEngine? = null
}
