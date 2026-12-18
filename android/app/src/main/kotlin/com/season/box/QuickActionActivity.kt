package com.season.box

import android.app.Activity
import android.app.KeyguardManager
import android.content.Intent
import android.os.Build
import android.os.Bundle
import androidx.core.content.getSystemService
import androidx.core.content.pm.ShortcutManagerCompat
import com.season.box.common.Components
import com.season.box.common.GlobalState
import com.season.box.common.QuickAction
import com.season.box.common.action
import com.season.box.common.shortcutId

class QuickActionActivity : Activity() {
    private var unlocking = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState != null) return finish()
        handle(intent)
    }

    // A caller that repeats an action before this instance is gone reaches it here, not onCreate.
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (!unlocking) handle(intent)
    }

    private fun handle(intent: Intent) {
        val action = QuickAction.entries.firstOrNull { it.action == intent.action } ?: return finish()
        val locked = getSystemService<KeyguardManager>()?.takeIf { it.isKeyguardLocked }
        if (intent.component == Components.quickActionInternal || locked == null) {
            perform(action)
            return finish()
        }
        // As SFA's ShortcutActivity: an outside caller acts only once the device is unlocked.
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return finish()
        unlocking = true
        locked.requestDismissKeyguard(
            this,
            object : KeyguardManager.KeyguardDismissCallback() {
                override fun onDismissSucceeded() {
                    unlocking = false
                    if (isFinishing || isDestroyed) return
                    perform(action)
                    finish()
                }

                override fun onDismissCancelled() = finish()

                override fun onDismissError() = finish()
            },
        )
    }

    private fun perform(action: QuickAction) {
        ShortcutManagerCompat.reportShortcutUsed(this, action.shortcutId)
        val starts = action == QuickAction.START || action == QuickAction.TOGGLE && !ServiceState.isRunRequested
        // The consent dialog needs the app on screen, and only this activity, in front now, may bring it there.
        if (starts && ServiceState.needsVpnConsent) openApp()
        when (action) {
            QuickAction.START -> ServiceState.handleStartAction()
            QuickAction.STOP -> ServiceState.handleStopAction()
            QuickAction.TOGGLE -> ServiceState.handleToggleAction()
        }
    }

    private fun openApp() {
        try {
            startActivity(Intent().setComponent(Components.mainActivity).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        } catch (error: Exception) {
            GlobalState.log("Unable to open the app for VPN consent: $error")
        }
    }
}
