package com.season.box.plugins

internal fun checkFailure(message: String?): String =
    message?.trim()?.takeIf { it.isNotEmpty() }?.let { "配置检查失败：$it" } ?: "配置检查失败"
