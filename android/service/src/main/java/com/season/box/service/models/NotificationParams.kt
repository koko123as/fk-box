package com.season.box.service.models

data class NotificationParams(
    val title: String = "MewBox",
    val stopText: String = "STOP",
    val onlyStatisticsProxy: Boolean = false,
    val showStopAction: Boolean = true,
)
