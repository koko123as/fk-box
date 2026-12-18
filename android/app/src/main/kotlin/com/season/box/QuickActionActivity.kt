package com.season.box

import android.app.Activity
import android.app.KeyguardManager
import android.content.Intent
import android.os.Build
import android.os.Bundle
import androidx.core.content.getSystemService
import androidx.core.content.pm.ShortcutManagerCompat
import com.season.box.common.Components
import com.season.box.common.QuickAction
import com.season.box.common.action
import com.season.box.common.shortcutId

class QuickActionActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handle(intent)
    }

    // A caller that repeats an action before this instance is gone reaches it here, not onCreate.
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handle(intent)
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
        locked.requestDismissKeyguard(
            this,
            object : KeyguardManager.KeyguardDismissCallback() {
                override fun onDismissSucceeded() {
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
        when (action) {
            QuickAction.START -> ServiceState.handleStartAction()
            QuickAction.STOP -> ServiceState.handleStopAction()
            QuickAction.TOGGLE -> ServiceState.handleToggleAction()
        }
    }
}
