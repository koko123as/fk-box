package com.season.box.singbox

import android.app.Service
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.IpPrefix
import android.net.NetworkCapabilities
import android.net.ProxyInfo
import android.net.VpnService
import android.os.Build
import android.os.ParcelFileDescriptor
import android.os.Process
import android.provider.Settings
import android.system.OsConstants
import android.util.Log
import io.nekohasekai.libbox.BridgeOptions
import io.nekohasekai.libbox.BridgeSession
import io.nekohasekai.libbox.ConnectionOwner
import io.nekohasekai.libbox.InterfaceUpdateListener
import io.nekohasekai.libbox.Libbox
import io.nekohasekai.libbox.LocalDNSTransport
import io.nekohasekai.libbox.NeighborUpdateListener
import io.nekohasekai.libbox.NetworkInterfaceIterator
import io.nekohasekai.libbox.Notification
import io.nekohasekai.libbox.PlatformInterface
import io.nekohasekai.libbox.PlatformUser
import io.nekohasekai.libbox.RoutePrefix
import io.nekohasekai.libbox.ShellSession
import io.nekohasekai.libbox.StringIterator
import io.nekohasekai.libbox.TunOptions
import io.nekohasekai.libbox.WIFIState
import java.net.Inet6Address
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.InterfaceAddress
import java.net.NetworkInterface
import io.nekohasekai.libbox.NetworkInterface as LibboxNetworkInterface

/**
 * The Android side of sing-box's libbox: it opens the TUN through [service]'s [VpnService.Builder],
 * protects the core's own sockets and reports connection owners and the default network. A [service]
 * that is no [VpnService] runs sing-box as a proxy alone, with no TUN to open and no socket to protect.
 */
class LibboxPlatform(
    private val service: Service,
    private val sessionName: String,
) : PlatformInterface {
    private val vpn = service as? VpnService
    private val connectivity = service.getSystemService(ConnectivityManager::class.java)
    private val networkMonitor = DefaultNetworkMonitor(connectivity)

    @Volatile
    private var tunnel: ParcelFileDescriptor? = null

    @Volatile
    var onNotification: ((Notification) -> Unit)? = null

    fun closeTun() {
        tunnel?.close()
        tunnel = null
    }

    override fun localDNSTransport(): LocalDNSTransport? = null

    override fun usePlatformAutoDetectInterfaceControl(): Boolean = true

    override fun autoDetectInterfaceControl(fd: Int) {
        vpn?.protect(fd)
    }

    override fun openTun(options: TunOptions): Int {
        val vpn = vpn ?: error("android: a proxy-only run has no TUN")
        if (VpnService.prepare(vpn) != null) error("android: missing VPN permission")
        val builder = vpn.Builder()
            .setSession(sessionName)
            .setMtu(options.mtu)
            .setBlocking(false)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) builder.setMetered(false)

        options.inet4Address.forEach { builder.addAddress(it.address(), it.prefix()) }
        options.inet6Address.forEach { builder.addAddress(it.address(), it.prefix()) }

        if (options.autoRoute) {
            if (options.dnsMode.value != Libbox.DNSModeDisabled) {
                options.dnsServerAddress.toList().forEach { builder.addDnsServer(it) }
            }
            addRoutes(builder, options)
            options.includePackage.toList().forEach { name ->
                applyPackage(name) { builder.addAllowedApplication(it) }
            }
            options.excludePackage.toList().forEach { name ->
                applyPackage(name) { builder.addDisallowedApplication(it) }
            }
        }

        if (options.isHTTPProxyEnabled && Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            builder.setHttpProxy(
                ProxyInfo.buildDirectProxy(
                    options.httpProxyServer,
                    options.httpProxyServerPort,
                    options.httpProxyBypassDomain.toList(),
                ),
            )
        }

        val pfd = builder.establish() ?: error("android: the VPN is not prepared or was revoked")
        closeTun()
        tunnel = pfd
        return pfd.fd
    }

    private fun addRoutes(builder: VpnService.Builder, options: TunOptions) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val inet4Routes = options.inet4RouteAddress.toPrefixList()
            when {
                inet4Routes.isNotEmpty() -> inet4Routes.forEach { builder.addRoute(it.toIpPrefix()) }
                options.inet4Address.hasNext() -> builder.addRoute("0.0.0.0", 0)
            }
            val inet6Routes = options.inet6RouteAddress.toPrefixList()
            when {
                inet6Routes.isNotEmpty() -> inet6Routes.forEach { builder.addRoute(it.toIpPrefix()) }
                options.inet6Address.hasNext() -> builder.addRoute("::", 0)
            }
            options.inet4RouteExcludeAddress.forEach { builder.excludeRoute(it.toIpPrefix()) }
            options.inet6RouteExcludeAddress.forEach { builder.excludeRoute(it.toIpPrefix()) }
        } else {
            options.inet4RouteRange.forEach { builder.addRoute(it.address(), it.prefix()) }
            options.inet6RouteRange.forEach { builder.addRoute(it.address(), it.prefix()) }
        }
    }

    private fun applyPackage(name: String, apply: (String) -> Unit) {
        try {
            apply(name)
        } catch (_: PackageManager.NameNotFoundException) {
            Log.w(TAG, "skipped an uninstalled package: $name")
        }
    }

    override fun findConnectionOwner(
        ipProtocol: Int,
        sourceAddress: String,
        sourcePort: Int,
        destinationAddress: String,
        destinationPort: Int,
    ): ConnectionOwner {
        val owner = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val uid = connectivity.getConnectionOwnerUid(
                ipProtocol,
                InetSocketAddress(sourceAddress, sourcePort),
                InetSocketAddress(destinationAddress, destinationPort),
            )
            if (uid == Process.INVALID_UID) error("android: connection owner not found")
            ConnectionOwner().also { it.userId = uid }
        } else {
            Libbox.findConnectionOwner(ipProtocol, sourceAddress, sourcePort, destinationAddress, destinationPort)
        }
        val packages = service.packageManager.getPackagesForUid(owner.userId)?.toList().orEmpty()
        owner.userName = packages.firstOrNull().orEmpty()
        owner.setAndroidPackageNames(StringArray(packages))
        return owner
    }

    override fun startDefaultInterfaceMonitor(listener: InterfaceUpdateListener) {
        networkMonitor.start(listener)
    }

    override fun closeDefaultInterfaceMonitor(listener: InterfaceUpdateListener) {
        networkMonitor.stop()
    }

    @Suppress("DEPRECATION")
    override fun getInterfaces(): NetworkInterfaceIterator {
        val system = NetworkInterface.getNetworkInterfaces()?.toList().orEmpty()
        val interfaces = connectivity.allNetworks.mapNotNull { network ->
            val linkProperties = connectivity.getLinkProperties(network) ?: return@mapNotNull null
            val capabilities = connectivity.getNetworkCapabilities(network) ?: return@mapNotNull null
            val name = linkProperties.interfaceName ?: return@mapNotNull null
            val networkInterface = system.find { it.name == name } ?: return@mapNotNull null
            LibboxNetworkInterface().apply {
                this.name = name
                index = networkInterface.index
                runCatching { mtu = networkInterface.mtu }
                dnsServer = StringArray(linkProperties.dnsServers.mapNotNull { it.hostAddress })
                gateway = StringArray(
                    linkProperties.routes
                        .filter { it.destination.prefixLength == 0 }
                        .mapNotNull { it.gateway }
                        .filterNot { it.isAnyLocalAddress }
                        .mapNotNull { it.hostAddress },
                )
                type = capabilities.interfaceType()
                addresses = StringArray(networkInterface.interfaceAddresses.map { it.toPrefix() })
                flags = networkInterface.dumpFlags(capabilities)
                metered = !capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED)
            }
        }
        return InterfaceArray(interfaces.iterator())
    }

    override fun underNetworkExtension(): Boolean = false

    override fun underAppStore(): Boolean = false

    override fun includeAllNetworks(): Boolean = false

    override fun readWIFIState(): WIFIState? = null

    override fun clearDNSCache() {
    }

    override fun sendNotification(notification: Notification) {
        onNotification?.invoke(notification)
    }

    override fun cancelNotification(identifier: String?, typeID: Int) {
    }

    override fun startNeighborMonitor(listener: NeighborUpdateListener?) {
    }

    override fun closeNeighborMonitor(listener: NeighborUpdateListener?) {
    }

    override fun registerMyInterface(name: String?) {
    }

    override fun usePlatformShell(): Boolean = false

    override fun checkPlatformShell() {
        error(UNSUPPORTED)
    }

    override fun openShellSession(
        user: PlatformUser?,
        command: String?,
        environ: StringIterator?,
        term: String?,
        rows: Int,
        cols: Int,
    ): ShellSession = error(UNSUPPORTED)

    override fun lookupUser(username: String?): PlatformUser = error(UNSUPPORTED)

    override fun lookupSFTPServer(): String = error(UNSUPPORTED)

    override fun readSystemSSHHostKey(): String = error(UNSUPPORTED)

    override fun tailscaleHostname(): String =
        Settings.Global.getString(service.contentResolver, Settings.Global.DEVICE_NAME)
            ?.takeIf { it.isNotBlank() }
            ?: "${Build.MANUFACTURER} ${Build.MODEL}"

    override fun usePlatformBridge(): Boolean = false

    override fun createBridge(options: BridgeOptions?): BridgeSession = error(UNSUPPORTED)

    private companion object {
        const val TAG = "LibboxPlatform"
        const val UNSUPPORTED = "android: not supported"
    }
}

private inline fun io.nekohasekai.libbox.RoutePrefixIterator.forEach(action: (RoutePrefix) -> Unit) {
    while (hasNext()) action(next())
}

private fun io.nekohasekai.libbox.RoutePrefixIterator.toPrefixList(): List<RoutePrefix> = buildList {
    forEach { add(it) }
}

private fun RoutePrefix.toIpPrefix() = IpPrefix(InetAddress.getByName(address()), prefix())

private fun NetworkCapabilities.interfaceType(): Int = when {
    hasTransport(NetworkCapabilities.TRANSPORT_WIFI) -> Libbox.InterfaceTypeWIFI
    hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) -> Libbox.InterfaceTypeCellular
    hasTransport(NetworkCapabilities.TRANSPORT_ETHERNET) -> Libbox.InterfaceTypeEthernet
    else -> Libbox.InterfaceTypeOther
}

private fun NetworkInterface.dumpFlags(capabilities: NetworkCapabilities): Int {
    var flags = 0
    if (capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)) {
        flags = OsConstants.IFF_UP or OsConstants.IFF_RUNNING
    }
    if (isLoopback) flags = flags or OsConstants.IFF_LOOPBACK
    if (isPointToPoint) flags = flags or OsConstants.IFF_POINTOPOINT
    if (supportsMulticast()) flags = flags or OsConstants.IFF_MULTICAST
    return flags
}

private fun InterfaceAddress.toPrefix(): String = if (address is Inet6Address) {
    "${Inet6Address.getByAddress(address.address).hostAddress}/$networkPrefixLength"
} else {
    "${address.hostAddress}/$networkPrefixLength"
}
