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
