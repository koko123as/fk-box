package com.season.box.plugins

/** What libbox said, trimmed; the app words and translates it. */
internal fun checkFailure(message: String?): String = message?.trim().orEmpty()

/** What the bridge answers and reports; Dart reads the same keys. */
internal fun singBoxStatus(available: Boolean, selected: Boolean, running: Boolean): Map<String, Boolean> =
    mapOf(
        "available" to available,
        "selected" to selected,
        "running" to running,
    )

/**
 * Tags each status with the order it was read in, under the engine's lock, and hands on only one newer than any
 * told before, so the stop of a released run that reports late never reads as the end of the run that replaced it.
 */
internal class StatusReports {
    private var read = 0L
    private var told = 0L

    @Synchronized
    fun tag(): Long = ++read

    @Synchronized
    fun tell(tag: Long, status: Map<String, Boolean>, onStatus: ((Map<String, Boolean>) -> Unit)?) {
        if (tag <= told) return
        told = tag
        onStatus?.invoke(status)
    }
}
