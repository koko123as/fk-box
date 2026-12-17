package com.season.box.plugins

import com.google.gson.GsonBuilder
import com.google.gson.JsonArray
import com.google.gson.JsonElement
import com.google.gson.JsonObject
import com.google.gson.JsonParser
import com.season.box.common.AccessControlMode
import com.season.box.service.models.VpnOptions

/**
 * The config one sing-box run takes from the one Dart sent, as that run's [VpnOptions] set it. With the
 * VPN on, the TUN takes only, or spares, the apps access control lists, as the VPN service's own TUN did; with it
 * off, sing-box runs as a proxy alone: no TUN, and a mixed inbound on the proxy port, open to the LAN when
 * asked, if the config has no proxy inbound of its own.
 */
internal object SingBoxRunConfig {
    private val gson = GsonBuilder().disableHtmlEscaping().setPrettyPrinting().create()
    private val proxyInbounds = setOf("mixed", "http", "socks")

    const val TUN_TAG = "tun-in"
    const val MIXED_TAG = "mixed-in"
    const val DEFAULT_PORT = 7890

    fun of(config: String, options: VpnOptions, ownPackage: String): String {
        val root = JsonParser.parseString(config).asJsonObject
        val inbounds = root.get("inbounds")?.takeIf { it.isJsonArray }?.asJsonArray ?: JsonArray()
        root.add(
            "inbounds",
            if (options.enable) withTun(inbounds, options, ownPackage) else proxyOnly(inbounds, options),
        )
        return gson.toJson(root)
    }

    private fun withTun(inbounds: JsonArray, options: VpnOptions, ownPackage: String): JsonArray {
        val result = JsonArray()
        var hasTun = false
        for (inbound in inbounds) {
            if (inbound.typeOf() == "tun") {
                hasTun = true
                result.add(withPackages(inbound.asJsonObject.deepCopy(), options, ownPackage))
            } else {
                result.add(inbound)
            }
        }
        if (!hasTun) {
            val tun = JsonObject().apply {
                addProperty("type", "tun")
                addProperty("tag", TUN_TAG)
                add("address", strings(listOf("172.19.0.1/30", "fdfe:dcba:9876::1/126")))
                addProperty("auto_route", true)
                addProperty("strict_route", true)
            }
            val withTun = JsonArray()
            withTun.add(withPackages(tun, options, ownPackage))
            withTun.addAll(result)
            return withTun
        }
        return result
    }

    private fun withPackages(tun: JsonObject, options: VpnOptions, ownPackage: String): JsonObject {
        tun.remove("include_package")
        tun.remove("exclude_package")
        val access = options.accessControlProps
        if (!access.enable) return tun
        when (access.mode) {
            AccessControlMode.ACCEPT_SELECTED ->
                tun.add("include_package", strings((access.acceptList + ownPackage).distinct()))

            AccessControlMode.REJECT_SELECTED -> {
                val spared = access.rejectList.filter { it != ownPackage }.distinct()
                if (spared.isNotEmpty()) tun.add("exclude_package", strings(spared))
            }
        }
        return tun
    }

    private fun proxyOnly(inbounds: JsonArray, options: VpnOptions): JsonArray {
        val port = options.port
        val result = JsonArray()
        for (inbound in inbounds) {
            if (inbound.typeOf() != "tun") result.add(inbound)
        }
        if (result.none { it.typeOf() in proxyInbounds }) {
            result.add(
                JsonObject().apply {
                    addProperty("type", "mixed")
                    addProperty("tag", MIXED_TAG)
                    addProperty("listen", if (options.allowLan) "0.0.0.0" else "127.0.0.1")
                    addProperty("listen_port", if (port in 1..65535) port else DEFAULT_PORT)
                },
            )
        }
        return result
    }

    private fun JsonElement.typeOf(): String? =
        takeIf { it.isJsonObject }?.asJsonObject?.get("type")?.takeIf { it.isJsonPrimitive }?.asString

    private fun strings(values: List<String>): JsonArray = JsonArray().apply { values.forEach { add(it) } }
}
