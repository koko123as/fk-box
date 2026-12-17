package com.season.box

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import com.season.box.common.SfaSettings

/** SFA's `BootReceiver` on `MY_PACKAGE_REPLACED`: the VPN that ran before the update starts again. */
class UpdateRestoreReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context?, intent: Intent?) {
        if (intent?.action != Intent.ACTION_MY_PACKAGE_REPLACED) return
        if (!SfaSettings.lastRunning) return
        handleAsync(Intent.ACTION_MY_PACKAGE_REPLACED) { ServiceState.handleBootCompleted() }
    }
}
