package com.season.box.singbox

import android.net.NetworkCapabilities
import org.junit.Assert.assertTrue
import org.junit.Test

class DefaultNetworkMonitorTest {
    @Test
    fun theDefaultNetworkIsNeverAVpn() {
        assertTrue(
            NetworkCapabilities.NET_CAPABILITY_NOT_VPN in DefaultNetworkMonitor.UNDERLYING_CAPABILITIES,
        )
    }

    @Test
    fun theDefaultNetworkReachesTheInternet() {
        val required = DefaultNetworkMonitor.UNDERLYING_CAPABILITIES
        assertTrue(NetworkCapabilities.NET_CAPABILITY_INTERNET in required)
        assertTrue(NetworkCapabilities.NET_CAPABILITY_NOT_RESTRICTED in required)
    }
}
