package com.season.box

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import com.season.box.common.SfaSettings

/** SFA's `BootReceiver` on an app update: the VPN that ran before the update started again, when asked to. */
class UpdateRestoreReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context?, intent: Intent?) {
        if (intent?.action != Intent.ACTION_MY_PACKAGE_REPLACED) return
        if (!SfaSettings.resumeAfterUpdate || !SfaSettings.lastRunning) return
        handleAsync(Intent.ACTION_MY_PACKAGE_REPLACED) { ServiceState.handleBootCompleted() }
    }
}
