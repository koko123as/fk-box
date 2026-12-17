package com.season.box.singbox

import io.nekohasekai.libbox.CommandClient
import io.nekohasekai.libbox.Libbox
import io.nekohasekai.libbox.TailscaleEndpointStatus
import io.nekohasekai.libbox.TailscalePeer
import io.nekohasekai.libbox.TailscalePingHandler
import io.nekohasekai.libbox.TailscalePingResult
import io.nekohasekai.libbox.TailscaleStatusHandler
import io.nekohasekai.libbox.TailscaleStatusUpdate
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/**
 * The tailscale endpoints of the running sing-box, read and driven through libbox's [CommandClient] over the
 * command socket [BoxService] serves. Every value is a plain map, as the Flutter channel carries it.
 */
object TailscaleCommands {
    fun subscribe(update: (List<Map<String, Any?>>) -> Unit, fail: (String) -> Unit): AutoCloseable {
        val client = Libbox.newStandaloneCommandClient()
        val session = client.subscribeTailscaleStatus(
            object : TailscaleStatusHandler {
                override fun onStatusUpdate(status: TailscaleStatusUpdate) = update(endpointsOf(status))

                override fun onError(message: String) = fail(message)
            },
        )
        return AutoCloseable {
            runCatching { session.close() }
            runCatching { client.disconnect() }
        }
    }

    /** An empty [stableId] clears the exit node. */
    fun setExitNode(endpoint: String, stableId: String) = withClient { it.setTailscaleExitNode(endpoint, stableId) }

    fun logout(endpoint: String) = withClient { it.tailscaleLogout(endpoint) }

    /** The first answer [peerIp] gives within [timeoutMs]. */
    fun ping(endpoint: String, peerIp: String, timeoutMs: Long): Map<String, Any?> {
        val done = CountDownLatch(1)
        var answer: Map<String, Any?>? = null
        var failure: String? = null
        val client = Libbox.newStandaloneCommandClient()
        val session = client.startTailscalePing(
            endpoint,
            peerIp,
            object : TailscalePingHandler {
                override fun onPingResult(result: TailscalePingResult) {
                    if (result.error.isNullOrEmpty()) answer = pingOf(result) else failure = result.error
                    done.countDown()
                }

                override fun onError(message: String) {
                    failure = message
                    done.countDown()
                }
            },
        )
        try {
            if (!done.await(timeoutMs, TimeUnit.MILLISECONDS)) throw SingBoxCallException("tailscale_ping_timeout")
        } finally {
            runCatching { session.close() }
            runCatching { client.disconnect() }
        }
        return answer ?: failure?.let { error(it) } ?: throw SingBoxCallException("tailscale_ping_failed")
    }

    private fun withClient(call: (CommandClient) -> Unit) {
        val client = Libbox.newStandaloneCommandClient()
        try {
            call(client)
        } finally {
            runCatching { client.disconnect() }
        }
    }

    private fun endpointsOf(update: TailscaleStatusUpdate): List<Map<String, Any?>> = buildList {
        val endpoints = update.endpoints()
        while (endpoints.hasNext()) add(endpointOf(endpoints.next()))
    }

    private fun endpointOf(status: TailscaleEndpointStatus): Map<String, Any?> {
        val peers = mutableListOf<Map<String, Any?>>()
        val groups = status.userGroups()
        while (groups.hasNext()) {
            val members = groups.next().peers()
            while (members.hasNext()) peers.add(peerOf(members.next()))
        }
        return mapOf(
            "tag" to status.endpointTag,
            "backendState" to status.backendState,
            "authUrl" to status.getAuthURL(),
            "networkName" to status.networkName,
            "self" to status.getSelf()?.let(::peerOf),
            "exitNode" to status.getExitNode()?.getStableID(),
            "peers" to peers,
        )
    }

    private fun peerOf(peer: TailscalePeer): Map<String, Any?> = mapOf(
        "id" to peer.getStableID(),
        "name" to peer.hostName,
        "dnsName" to peer.getDNSName(),
        "os" to peer.getOS(),
        "addrs" to peer.tailscaleIPs().toList(),
        "online" to peer.online,
        "exitOption" to peer.exitNodeOption,
        "expired" to peer.expired,
        "lastSeen" to peer.lastSeen,
        "keyExpiry" to peer.keyExpiry,
        "rx" to peer.rxBytes,
        "tx" to peer.txBytes,
    )

    private fun pingOf(result: TailscalePingResult): Map<String, Any?> = mapOf(
        "latencyMs" to result.latencyMs,
        "direct" to result.isDirect,
        "endpoint" to result.endpoint,
        "peerRelay" to result.peerRelay,
        "derpRegion" to result.getDERPRegionCode(),
    )
}
