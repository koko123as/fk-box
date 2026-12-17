package com.season.box.service

import com.season.box.service.models.Traffic
import com.season.box.service.models.speedText

/** What the notification shows while the core feeds no rates. */
internal val idleSpeedText = Traffic(up = 0, down = 0).speedText

internal fun speedTextOf(traffic: Traffic?): String = traffic?.speedText ?: idleSpeedText
