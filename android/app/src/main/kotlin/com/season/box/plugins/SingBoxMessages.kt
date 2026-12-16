package com.season.box.plugins

internal fun checkFailure(message: String?): String =
    message?.trim()?.takeIf { it.isNotEmpty() }?.let { "配置检查失败：$it" } ?: "配置检查失败"

/** What the bridge answers and reports; Dart reads the same keys. */
internal fun singBoxStatus(available: Boolean, selected: Boolean, running: Boolean): Map<String, Boolean> =
    mapOf(
        "available" to available,
        "selected" to selected,
        "running" to running,
    )
