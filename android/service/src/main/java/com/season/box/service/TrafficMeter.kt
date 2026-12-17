package com.season.box.service

import com.season.box.service.models.Traffic
import com.season.box.service.models.speedText

/** sing-box feeds no rates to the service, so the notification shows idle ones. */
internal val idleSpeedText = Traffic(up = 0, down = 0).speedText
