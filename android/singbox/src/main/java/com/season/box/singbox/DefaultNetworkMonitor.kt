package com.season.box.singbox

import android.net.ConnectivityManager
import android.net.LinkProperties
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import io.nekohasekai.libbox.InterfaceUpdateListener

/**
 * Reports the underlying default network to sing-box. Since Android P the default network callback
 * returns the VPN itself, so newer releases ask for the best matching non-restricted network instead.
 */
internal class DefaultNetworkMonitor(private val connectivity: ConnectivityManager) {
    private val handler by lazy {
        Handler(HandlerThread("singbox-network").apply { start() }.looper)
    }
    private val request = NetworkRequest.Builder()
        .addCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
        .addCapability(NetworkCapabilities.NET_CAPABILITY_NOT_RESTRICTED)
        .build()

    @Volatile
    private var listener: InterfaceUpdateListener? = null

    @Volatile
    private var network: Network? = null
    private var registered = false

    private val callback = object : ConnectivityManager.NetworkCallback() {
        override fun onAvailable(network: Network) {
            this@DefaultNetworkMonitor.network = network
            report(network)
        }

        override fun onLinkPropertiesChanged(network: Network, linkProperties: LinkProperties) {
            if (network == this@DefaultNetworkMonitor.network) report(network)
        }

        override fun onLost(network: Network) {
            if (network != this@DefaultNetworkMonitor.network) return
            this@DefaultNetworkMonitor.network = null
            report(null)
        }
    }

    @Synchronized
    fun start(listener: InterfaceUpdateListener) {
        this.listener = listener
        if (!registered) {
            register()
            registered = true
        }
        handler.post { network?.let(::report) }
    }

    @Synchronized
    fun stop() {
        listener = null
        network = null
        if (!registered) return
        registered = false
        runCatching { connectivity.unregisterNetworkCallback(callback) }
    }

    private fun register() {
        when {
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.S ->
                connectivity.registerBestMatchingNetworkCallback(request, callback, handler)

            Build.VERSION.SDK_INT >= Build.VERSION_CODES.P ->
                connectivity.requestNetwork(request, callback, handler)

            Build.VERSION.SDK_INT >= Build.VERSION_CODES.O ->
                connectivity.registerDefaultNetworkCallback(callback, handler)

            else -> connectivity.registerDefaultNetworkCallback(callback)
        }
    }

    private fun report(network: Network?) {
        val listener = listener ?: return
        if (network == null) {
            listener.updateDefaultInterface("", -1, false, false)
            return
        }
        repeat(10) {
            val name = connectivity.getLinkProperties(network)?.interfaceName
            val index = name?.let { runCatching { java.net.NetworkInterface.getByName(it)?.index }.getOrNull() }
            if (name != null && index != null) {
                listener.updateDefaultInterface(name, index, false, false)
                return
            }
            Thread.sleep(100)
        }
    }
}
