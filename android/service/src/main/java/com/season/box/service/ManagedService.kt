package com.season.box.service

import android.app.Service
import com.season.box.common.BroadcastAction
import com.season.box.common.EXTRA_FAILURE_REASON
import com.season.box.common.GlobalState
import com.season.box.common.RunId
import com.season.box.common.putRunId
import com.season.box.common.sendBroadcast
import com.season.box.service.models.VpnOptions

interface ManagedService {
    /** The Core is handed the run's tunnel only if [admitted] still says so at that moment. */
    fun start(run: RunId, options: VpnOptions, admitted: () -> Boolean)

    /** False once the service has ended [run], whether or not anyone has heard of it. */
    fun holds(run: RunId): Boolean

    fun stop()
}

internal fun Service.notifyVpnStartRequested() {
    GlobalState.log("VPN start requested")
    BroadcastAction.VPN_START_REQUESTED.sendBroadcast()
}

internal fun Service.notifyVpnRevoked(run: RunId) {
    GlobalState.log("VPN permission revoked")
    BroadcastAction.VPN_REVOKED.sendBroadcast { putRunId(run) }
}

internal fun Service.notifyRunFailed(run: RunId, reason: String?) {
    GlobalState.log("The Core ended its run: ${reason ?: "no reason given"}")
    BroadcastAction.RUN_FAILED.sendBroadcast {
        putRunId(run)
        reason?.let { putExtra(EXTRA_FAILURE_REASON, it) }
    }
}
