package com.season.box.common

import android.content.Context
import android.content.SharedPreferences

/**
 * The SFA-style options the Android side reads itself, outside any run the app hands it: the VPN builder,
 * libbox's setup, the service notification and the broadcast receivers all run without Flutter. Flutter
 * reads and writes them through `SfaSettingsPlugin`.
 */
object SfaSettings {
    private const val FILE = "sfa_settings"

    const val ALLOW_BYPASS = "allow_bypass"
    const val AUTO_REDIRECT = "auto_redirect"
    const val SYSTEM_PROXY_ENABLED = "system_proxy_enabled"
    const val OOM_KILLER_ENABLED = "oom_killer_enabled"
    const val OOM_KILLER_DISABLED = "oom_killer_disabled"
    const val OOM_MEMORY_LIMIT_MB = "oom_memory_limit_mb"
    const val DISABLE_DEPRECATED_WARNINGS = "disable_deprecated_warnings"
    const val DYNAMIC_NOTIFICATION = "dynamic_notification"
    const val PER_APP_MANAGED_MODE = "per_app_managed_mode"
    const val BACKGROUND_PROFILE_UPDATE = "background_profile_update"

    private const val MANAGED_LIST = "per_app_managed_list"
    private const val MANAGED_EXCLUDED = "per_app_managed_excluded"
    private const val LAST_RUNNING = "last_running"

    const val DEFAULT_OOM_MEMORY_LIMIT_MB = 50L

    /** SFA's `BoxSettings` bounds for the memory limit. */
    val OOM_MEMORY_LIMIT_RANGE = 10L..4096L

    private val booleans = mapOf(
        ALLOW_BYPASS to false,
        AUTO_REDIRECT to false,
        SYSTEM_PROXY_ENABLED to true,
        OOM_KILLER_ENABLED to false,
        OOM_KILLER_DISABLED to true,
        DISABLE_DEPRECATED_WARNINGS to false,
        DYNAMIC_NOTIFICATION to true,
        PER_APP_MANAGED_MODE to false,
        BACKGROUND_PROFILE_UPDATE to false,
    )

    private val preferences: SharedPreferences
        get() = GlobalState.application.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    fun all(): Map<String, Any> = buildMap {
        booleans.keys.forEach { put(it, boolean(it)) }
        put(OOM_MEMORY_LIMIT_MB, oomMemoryLimitMb)
    }

    fun isKnown(key: String): Boolean = key in booleans || key == OOM_MEMORY_LIMIT_MB

    /** Whether Flutter may store [value] under [key]: a boolean for a switch, a whole number in range for the limit. */
    fun accepts(key: String, value: Any?): Boolean = when (key) {
        in booleans -> value is Boolean
        OOM_MEMORY_LIMIT_MB -> (value is Int || value is Long) && (value as Number).toLong() in OOM_MEMORY_LIMIT_RANGE
        else -> false
    }

    fun boolean(key: String): Boolean = preferences.getBoolean(key, booleans[key] ?: false)

    fun put(key: String, value: Any?) {
        preferences.edit().apply {
            when (value) {
                is Boolean -> putBoolean(key, value)
                is Number -> putLong(key, value.toLong())
                else -> remove(key)
            }
        }.apply()
    }

    val allowBypass: Boolean
        get() = boolean(ALLOW_BYPASS)

    val autoRedirect: Boolean
        get() = boolean(AUTO_REDIRECT)

    var systemProxyEnabled: Boolean
        get() = boolean(SYSTEM_PROXY_ENABLED)
        set(value) = put(SYSTEM_PROXY_ENABLED, value)

    val oomKillerEnabled: Boolean
        get() = boolean(OOM_KILLER_ENABLED)

    val oomKillerDisabled: Boolean
        get() = boolean(OOM_KILLER_DISABLED)

    val oomMemoryLimitMb: Long
        get() = preferences.getLong(OOM_MEMORY_LIMIT_MB, DEFAULT_OOM_MEMORY_LIMIT_MB)
            .takeIf { it > 0 } ?: DEFAULT_OOM_MEMORY_LIMIT_MB

    val dynamicNotification: Boolean
        get() = boolean(DYNAMIC_NOTIFICATION)

    val perAppManagedMode: Boolean
        get() = boolean(PER_APP_MANAGED_MODE)

    val backgroundProfileUpdate: Boolean
        get() = boolean(BACKGROUND_PROFILE_UPDATE)

    /** The apps managed mode keeps out of the VPN, as the last scan of the installed apps found them. */
    var perAppManagedList: Set<String>
        get() = preferences.getStringSet(MANAGED_LIST, emptySet()).orEmpty()
        set(value) = preferences.edit().putStringSet(MANAGED_LIST, value).apply()

    /** How many managed apps the last TUN the VPN opened actually kept out; 0 before one has. */
    var perAppManagedExcluded: Int
        get() = preferences.getLong(MANAGED_EXCLUDED, 0L).toInt().coerceAtLeast(0)
        set(value) = preferences.edit().putLong(MANAGED_EXCLUDED, value.toLong()).apply()

    /**
     * The managed apps among those the VPN builder took as disallowed: a name Android did not know is not
     * counted, and neither is a disallowed app managed mode did not choose.
     */
    fun managedExcludedCount(disallowed: Collection<String>, managed: Set<String>): Int =
        disallowed.toSet().count { it in managed }

    /** Whether sing-box ran when the process last told; an update that replaced the app resumes from it, as SFA's `startedByUser`. */
    var lastRunning: Boolean
        get() = preferences.getBoolean(LAST_RUNNING, false)
        set(value) {
            if (lastRunning != value) preferences.edit().putBoolean(LAST_RUNNING, value).commit()
        }
}
