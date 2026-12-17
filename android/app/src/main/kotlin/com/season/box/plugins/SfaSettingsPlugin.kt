package com.season.box.plugins

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.util.Log
import androidx.core.content.pm.ShortcutManagerCompat
import com.season.box.ShortcutActivity
import com.season.box.common.Components
import com.season.box.common.R as CommonR
import com.season.box.common.SfaSettings
import com.season.box.packages.ManagedPackages
import com.season.box.service.ServiceConfig
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Flutter's side of [SfaSettings], B-box's `settings.set` in `BoxBridge.saveSettings`: a setting the VPN builder or
 * the status subscription reads at start reruns a running sing-box and is put back if that fails
 * (`ServiceSettingsChange`); every change reloads libbox's setup options, and the rest wait for the next start.
 */
class SfaSettingsPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private lateinit var channel: MethodChannel
    private lateinit var context: Context
    private val main = Handler(Looper.getMainLooper())

    // A reload blocks on libbox, and one change at a time keeps them in the order Dart sent them.
    private val worker: ExecutorService = Executors.newSingleThreadExecutor { task ->
        Thread(task, "sfa-settings").apply { isDaemon = true }
    }

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "${Components.PACKAGE_NAME}/sfa_settings")
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getAll" -> worker.execute { answer(result) { snapshot() } }

            "set" -> {
                val key = call.argument<String>("key")
                val value = call.argument<Any>("value")
                if (key == null || !SfaSettings.accepts(key, value)) {
                    result.error("invalid_setting", "invalid setting: $key", null)
                    return
                }
                worker.execute { answer(result) { save(key, value).let { snapshot() } } }
            }

            "setSystemProxyEnabled" -> {
                val enabled = call.arguments as? Boolean
                if (enabled == null) {
                    result.error("invalid_setting", "invalid system proxy state", null)
                    return
                }
                worker.execute { answer(result) { setSingBoxSystemProxyEnabled(enabled).let { snapshot() } } }
            }

            "requestPinShortcut" -> result.success(
                ShortcutActivity.requestPin(context, context.getString(CommonR.string.shortcut_toggle)),
            )

            else -> result.notImplemented()
        }
    }

    private fun snapshot(): Map<String, Any?> = SfaSettings.all() + mapOf(
        PIN_SHORTCUT_SUPPORTED to ShortcutManagerCompat.isRequestPinShortcutSupported(context),
        MANAGED_COUNT to SfaSettings.perAppManagedList.size,
        SYSTEM_PROXY to runCatching { singBoxSystemProxyStatus() }.getOrNull(),
    )

    private fun save(key: String, value: Any?) {
        val previous = SfaSettings.all()[key]
        if (previous == normalized(value)) return
        if (key in AUTO_RESTART) {
            change(key, previous, value)
        } else {
            SfaSettings.put(key, value)
            if (key == SfaSettings.PER_APP_MANAGED_MODE && SfaSettings.perAppManagedMode) ManagedPackages.scan(context)
        }
        reloadSingBoxSetup(context)
    }

    /** B-box's `ServiceSettingsChange.apply`: a rerun that fails puts the old value back and runs that again. */
    private fun change(key: String, previous: Any?, value: Any?) {
        SfaSettings.put(key, value)
        try {
            reloadSingBoxRun()
            if (key == SfaSettings.DYNAMIC_NOTIFICATION && value == false) ServiceConfig.updateTraffic(null)
        } catch (error: Exception) {
            val restore = runCatching {
                SfaSettings.put(key, previous)
                reloadSingBoxRun()
            }.exceptionOrNull()
            restore?.let(error::addSuppressed)
            throw error
        }
    }

    private fun answer(result: MethodChannel.Result, block: () -> Any?) {
        val outcome = runCatching(block)
        main.post {
            outcome.fold(
                onSuccess = { result.success(it) },
                onFailure = {
                    Log.w(TAG, "sfa settings: ${it.message}")
                    result.error("sfa_settings", it.message, null)
                },
            )
        }
    }

    private companion object {
        const val TAG = "SfaSettingsPlugin"
        const val PIN_SHORTCUT_SUPPORTED = "pin_shortcut_supported"
        const val MANAGED_COUNT = "per_app_managed_count"
        const val SYSTEM_PROXY = "system_proxy"

        /** B-box's `autoRestart` toggles: Android reads them when the VPN starts. */
        val AUTO_RESTART = setOf(SfaSettings.ALLOW_BYPASS, SfaSettings.DYNAMIC_NOTIFICATION)

        fun normalized(value: Any?): Any? = if (value is Int) value.toLong() else value
    }
}
