package com.season.box.service

import com.season.box.service.models.NotificationParams
import com.season.box.service.models.Traffic
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.asStateFlow

object ServiceConfig {
    private val mutableNotificationParams = MutableStateFlow(NotificationParams())

    val notificationParams = mutableNotificationParams.asStateFlow()

    fun updateNotificationParams(params: NotificationParams) {
        mutableNotificationParams.value = params
    }

    private val mutableTraffic = MutableStateFlow<Traffic?>(null)

    /** The rates the running core measures, or null while it feeds none. */
    val traffic = mutableTraffic.asStateFlow()

    fun updateTraffic(traffic: Traffic?) {
        mutableTraffic.value = traffic
    }
}
