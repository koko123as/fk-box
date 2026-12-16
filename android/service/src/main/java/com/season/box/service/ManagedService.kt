package com.season.box.service

import android.app.Service
import android.content.ComponentCallbacks2
import com.season.box.common.BroadcastAction
import com.season.box.common.GlobalState
import com.season.box.common.RunId
import com.season.box.common.putRunId
import com.season.box.common.sendBroadcast
import com.season.box.core.Core
import com.season.box.service.models.VpnOptions
import java.util.concurrent.Executor
import java.util.concurrent.Executors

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

// Memory callbacks run on the main thread, and a Core call can wait there for a
// session to open.
private val coreMemoryCalls =
    Executors.newSingleThreadExecutor { task -> Thread(task, "core-memory").apply { isDaemon = true } }

// UI_HIDDEN reaches the services too, since they share the activity's process,
// and Android 14 stopped delivering the running levels this answers to.
@Suppress("DEPRECATION")
internal fun trimCoreMemory(
    level: Int,
    calls: Executor = coreMemoryCalls,
) = calls.execute {
    MitmPressure.onTrimMemory(level)
    if (level == ComponentCallbacks2.TRIM_MEMORY_RUNNING_LOW ||
        level == ComponentCallbacks2.TRIM_MEMORY_RUNNING_CRITICAL
    ) {
        Core.forceGC()
    }
}

internal fun lowCoreMemory(calls: Executor = coreMemoryCalls) =
    calls.execute {
        MitmPressure.onLowMemory()
        Core.forceGC()
    }
