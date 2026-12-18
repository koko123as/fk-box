package com.season.box.service

import android.content.Intent
import android.os.Binder
import android.os.IBinder
import com.season.box.common.RunId
import com.season.box.service.models.VpnOptions
import com.season.box.service.modules.ServiceModules
import android.net.VpnService as SystemVpnService

class VpnService : SystemVpnService(), ManagedService, RunResources {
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
        val service: VpnService
            get() = this@VpnService
    }

    override fun onBind(intent: Intent): IBinder? =
        if (intent.action == SystemVpnService.SERVICE_INTERFACE) {
            super.onBind(intent)
        } else {
            binder
        }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent.isAppStop()) return leaveForeground(modules, startId)
        if (intent.isAppStart()) return enterForeground(modules)
        // Only always-on VPN starts the service without the app's mark.
        notifyVpnStartRequested()
        return super.onStartCommand(intent, flags, startId)
    }

    override fun onRevoke() {
        val revoked = try {
            runs.end()
        } finally {
            stopSelf()
        }
        revoked?.let(::notifyVpnRevoked)
    }

    override fun openTunnel(options: VpnOptions, failed: (String?) -> Unit): Tunnel =
        TunEngines.require().open(this, options, failed)

    override fun runFailed(run: RunId, reason: String?) = notifyRunFailed(run, reason)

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
}
