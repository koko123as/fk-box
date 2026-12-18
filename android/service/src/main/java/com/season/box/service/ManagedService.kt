package com.season.box.service

import android.app.Service
import android.content.Context
import android.content.Intent
import androidx.core.content.ContextCompat
import com.season.box.common.BroadcastAction
import com.season.box.common.EXTRA_FAILURE_REASON
import com.season.box.common.GlobalState
import com.season.box.common.RunId
import com.season.box.common.putRunId
import com.season.box.common.sendBroadcast
import com.season.box.common.startForeground
import com.season.box.service.models.VpnOptions
import com.season.box.service.modules.ServiceModules
import com.season.box.service.modules.placeholderNotification
import com.season.box.service.modules.removeForeground

interface ManagedService {
    /** The Core is handed the run's tunnel only if [admitted] still says so at that moment. */
    fun start(run: RunId, options: VpnOptions, admitted: () -> Boolean)

    /** False once the service has ended [run], whether or not anyone has heard of it. */
    fun holds(run: RunId): Boolean

    fun stop()
}

/** Marks the app's own start, which SFA's `BoxService.startNow` makes with `startForegroundService`. */
const val EXTRA_APP_START = "app_start"

const val EXTRA_APP_STOP = "app_stop"

internal fun Intent?.isAppStart(): Boolean = this?.getBooleanExtra(EXTRA_APP_START, false) == true

internal fun Intent?.isAppStop(): Boolean = this?.getBooleanExtra(EXTRA_APP_STOP, false) == true

/** Android ends the app when a service stops before the `startForeground` its foreground start owes. */
object ForegroundStarts {
    private val pending = mutableMapOf<String, Int>()

    @Synchronized
    fun requested(name: String) {
        pending[name] = (pending[name] ?: 0) + 1
    }

    @Synchronized
    fun answered(name: String) {
        val left = (pending[name] ?: return) - 1
        if (left > 0) pending[name] = left else pending.remove(name)
    }

    @Synchronized
    fun isPending(name: String): Boolean = name in pending
}

fun Context.startManagedService(intent: Intent, mark: String = EXTRA_APP_START): Boolean {
    val name = intent.component?.className ?: return false
    ForegroundStarts.requested(name)
    return runCatching {
        ContextCompat.startForegroundService(this, Intent(intent).putExtra(mark, true))
    }.onFailure {
        ForegroundStarts.answered(name)
        GlobalState.log("Unable to start $name in the foreground: $it")
    }.isSuccess
}

fun Context.stopManagedService(intent: Intent) {
    val name = intent.component?.className
    if (name != null && ForegroundStarts.isPending(name) && startManagedService(intent, EXTRA_APP_STOP)) return
    runCatching { stopService(intent) }
        .onFailure { GlobalState.log("Unable to stop $name: $it") }
}

/** Android wants the notification of a service started in the foreground at once, as SFA shows it. */
internal fun Service.enterForeground(modules: ServiceModules): Int {
    runCatching(modules::start).onFailure { error ->
        GlobalState.log("Unable to enter the foreground: $error")
        runCatching { startForeground(placeholderNotification()) }
        removeForeground()
        stopSelf()
    }
    ForegroundStarts.answered(javaClass.name)
    return Service.START_NOT_STICKY
}

internal fun Service.leaveForeground(modules: ServiceModules, startId: Int): Int {
    enterForeground(modules)
    stopSelfResult(startId)
    return Service.START_NOT_STICKY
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
