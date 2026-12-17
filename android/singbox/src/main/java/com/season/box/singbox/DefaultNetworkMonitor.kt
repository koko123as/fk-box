package com.season.box.singbox

import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.net.NetworkRequest
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import io.nekohasekai.libbox.InterfaceUpdateListener
import java.net.NetworkInterface

/**
 * Reports the underlying default network to sing-box. Since Android P the default network callback
 * returns the VPN itself, so newer releases ask for the best matching network that is no VPN.
 */
internal class DefaultNetworkMonitor(private val connectivity: ConnectivityManager) {
    private val handler by lazy {
        Handler(HandlerThread("network-callback").apply { start() }.looper)
    }
    private val request = NetworkRequest.Builder()
        .apply { UNDERLYING_CAPABILITIES.forEach { addCapability(it) } }
        .build()

    @Volatile
    var defaultNetwork: Network? = null
        private set

    @Volatile
    private var listener: InterfaceUpdateListener? = null
    private var registered = false

    private val callback = object : ConnectivityManager.NetworkCallback() {
        override fun onAvailable(network: Network) {
            defaultNetwork = network
            checkDefaultInterfaceUpdate(network)
        }

        override fun onCapabilitiesChanged(network: Network, networkCapabilities: NetworkCapabilities) {
            if (network == defaultNetwork) checkDefaultInterfaceUpdate(network)
        }

        override fun onLost(network: Network) {
            if (network != defaultNetwork) return
            defaultNetwork = null
            checkDefaultInterfaceUpdate(null)
        }
    }

    @Synchronized
    fun start() {
        if (!registered) {
            register()
            registered = true
        }
        defaultNetwork = connectivity.activeNetwork?.takeIf(::underlying)
    }

    @Synchronized
    fun stop() {
        if (!registered) return
        registered = false
        defaultNetwork = null
        runCatching { connectivity.unregisterNetworkCallback(callback) }
    }

    fun setListener(listener: InterfaceUpdateListener?) {
        this.listener = listener
        checkDefaultInterfaceUpdate(defaultNetwork)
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

    private fun underlying(network: Network): Boolean {
        val capabilities = connectivity.getNetworkCapabilities(network) ?: return false
        return UNDERLYING_CAPABILITIES.all { capabilities.hasCapability(it) }
    }

    private fun checkDefaultInterfaceUpdate(network: Network?) {
        val listener = listener ?: return
        if (network == null) {
            listener.updateDefaultInterface("", -1, false, false)
            return
        }
        repeat(10) {
            val name = connectivity.getLinkProperties(network)?.interfaceName
            val index = name?.let { runCatching { NetworkInterface.getByName(it).index }.getOrNull() }
            if (name != null && index != null) {
                listener.updateDefaultInterface(name, index, false, false)
                return
            }
            Thread.sleep(100)
        }
    }

    internal companion object {
        val UNDERLYING_CAPABILITIES = intArrayOf(
            NetworkCapabilities.NET_CAPABILITY_INTERNET,
            NetworkCapabilities.NET_CAPABILITY_NOT_VPN,
            NetworkCapabilities.NET_CAPABILITY_NOT_RESTRICTED,
        )
    }
}
