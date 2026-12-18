package com.season.box

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.os.Bundle
import androidx.core.content.pm.ShortcutInfoCompat
import androidx.core.content.pm.ShortcutManagerCompat
import androidx.core.graphics.drawable.IconCompat
import com.season.box.common.QuickAction
import com.season.box.common.R as CommonR
import com.season.box.common.quickIntent

/** SFA's `ShortcutActivity`: the launcher's own shortcut picker places a toggle for the VPN on the home screen. */
class ShortcutActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (intent?.action == Intent.ACTION_CREATE_SHORTCUT) {
            val shortcut = toggleShortcut(this, getString(CommonR.string.shortcut_toggle))
            setResult(RESULT_OK, ShortcutManagerCompat.createShortcutResultIntent(this, shortcut))
        } else {
            setResult(RESULT_CANCELED)
        }
        finish()
    }

    companion object {
        private const val PINNED_TOGGLE_ID = "pinned_toggle"

        fun toggleShortcut(context: Context, label: String): ShortcutInfoCompat =
            ShortcutInfoCompat.Builder(context, PINNED_TOGGLE_ID)
                .setShortLabel(label)
                .setIcon(IconCompat.createWithResource(context, R.drawable.ic_shortcut_toggle))
                .setIntent(QuickAction.TOGGLE.quickIntent)
                .build()

        /** False when the launcher pins no shortcuts. */
        fun requestPin(context: Context, label: String): Boolean {
            if (!ShortcutManagerCompat.isRequestPinShortcutSupported(context)) return false
            return ShortcutManagerCompat.requestPinShortcut(context, toggleShortcut(context, label), null)
        }
    }
}
