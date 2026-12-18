package com.season.box.service

import android.app.Service
import android.content.Intent
import android.os.Binder
import android.os.IBinder
import com.season.box.common.RunId
import com.season.box.service.models.VpnOptions
import com.season.box.service.modules.ServiceModules

class ProxyService : Service(), ManagedService, RunResources {
    private val modules = ServiceModules(this)
    private val runs = ManagedRuns(this)
    private val binder = LocalBinder()

    override fun onDestroy() {
        try {
            runs.end()
        } finally {
            modules.stop()
            super.onDestroy()
        }
    }

    inner class LocalBinder : Binder() {
        val service: ProxyService
            get() = this@ProxyService
    }

    override fun onBind(intent: Intent): IBinder = binder

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int = when {
        intent.isAppStop() -> leaveForeground(modules, startId)
        intent.isAppStart() -> enterForeground(modules)
        else -> super.onStartCommand(intent, flags, startId)
    }

    override fun start(run: RunId, options: VpnOptions, admitted: () -> Boolean) =
        runs.start(run, options, admitted)

    override fun holds(run: RunId): Boolean = runs.holds(run)

    override fun stop() {
        try {
            runs.end()
        } finally {
            stopSelf()
        }
    }

    override fun startModules() = modules.start()

    override fun stopModules() = modules.stop()

    /** The selected engine runs as a proxy alone, with no tunnel. */
    override fun openTunnel(options: VpnOptions, failed: (String?) -> Unit): Tunnel? =
        TunEngines.selected?.openProxy(this, options, failed)

    override fun runFailed(run: RunId, reason: String?) = notifyRunFailed(run, reason)
}
