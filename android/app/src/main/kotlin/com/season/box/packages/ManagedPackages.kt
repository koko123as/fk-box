package com.season.box.packages

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.util.Log
import com.season.box.common.SfaSettings
import java.util.concurrent.Executors

/**
 * SFA's managed per-app proxy mode: the apps [PackageResolver] takes for Chinese ones stay out of the VPN, and
 * an app installed or removed while the process lives updates that list, as SFA's `AppChangeReceiver` does.
 */
internal object ManagedPackages {
    private const val TAG = "ManagedPackages"
    private val worker = Executors.newSingleThreadExecutor { task ->
        Thread(task, "managed-packages").apply { isDaemon = true }
    }

    @Volatile
    private var watching = false

    /** Scans every installed app again; [done] gets how many it keeps out. */
    fun rescan(context: Context, done: (Result<Int>) -> Unit = {}) {
        val app = context.applicationContext
        worker.execute {
            done(
                runCatching {
                    val names = PackageResolver(app.packageManager, app.packageName).getChinaPackageNames().toSet()
                    SfaSettings.perAppManagedList = names
                    names.size
                },
            )
        }
    }

    fun watch(context: Context, onChange: () -> Unit) {
        if (watching) return
        watching = true
        val app = context.applicationContext
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                val name = intent.data?.schemeSpecificPart ?: return
                if (!SfaSettings.perAppManagedMode || name == app.packageName) return
                val removed = intent.action == Intent.ACTION_PACKAGE_FULLY_REMOVED
                worker.execute {
                    val changed = runCatching { update(app, name, removed) }
                        .onFailure { Log.w(TAG, "update $name: ${it.message}") }
                        .getOrDefault(false)
                    if (changed) onChange()
                }
            }
        }
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_PACKAGE_ADDED)
            addAction(Intent.ACTION_PACKAGE_REPLACED)
            addAction(Intent.ACTION_PACKAGE_FULLY_REMOVED)
            addDataScheme("package")
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            app.registerReceiver(receiver, filter, Context.RECEIVER_EXPORTED)
        } else {
            app.registerReceiver(receiver, filter)
        }
    }

    private fun update(context: Context, name: String, removed: Boolean): Boolean {
        val current = SfaSettings.perAppManagedList
        val china = !removed && PackageResolver(context.packageManager, context.packageName).isChinaPackage(name)
        val next = if (china) current + name else current - name
        if (next == current) return false
        SfaSettings.perAppManagedList = next
        return true
    }
}
