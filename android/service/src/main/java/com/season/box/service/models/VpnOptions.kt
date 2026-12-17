package com.season.box.service.models

import com.season.box.common.AccessControlMode

data class AccessControlProps(
    val enable: Boolean,
    val mode: AccessControlMode,
    val acceptList: List<String>,
    val rejectList: List<String>,
)

/** What one run takes from Flutter; the tunnel itself comes from the sing-box config. */
data class VpnOptions(
    val enable: Boolean,
    val port: Int,
    val accessControlProps: AccessControlProps,
    val allowLan: Boolean = false,
)
