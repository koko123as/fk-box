package com.season.box.plugins

import com.google.gson.JsonObject
import com.google.gson.JsonParser
import com.season.box.common.AccessControlMode
import com.season.box.service.models.AccessControlProps
import com.season.box.service.models.VpnOptions
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Test

class SingBoxRunConfigTest {
    private val profile = """
        {
          "inbounds": [
            {"type": "tun", "tag": "tun-in", "include_package": ["stale"]},
            {"type": "direct", "tag": "dns-in"}
          ],
          "outbounds": [{"type": "direct", "tag": "direct"}]
        }
    """.trimIndent()

    private fun options(
        vpn: Boolean = true,
        port: Int = 7891,
        access: AccessControlProps = AccessControlProps(
            enable = false,
            mode = AccessControlMode.REJECT_SELECTED,
            acceptList = emptyList(),
            rejectList = emptyList(),
        ),
    ) = VpnOptions(
        enable = vpn,
        port = port,
                accessControlProps = access,
                    )

    private fun access(mode: AccessControlMode, accept: List<String>, reject: List<String>) =
        AccessControlProps(enable = true, mode = mode, acceptList = accept, rejectList = reject)

    private fun inbounds(config: String) =
        JsonParser.parseString(config).asJsonObject.getAsJsonArray("inbounds").map { it.asJsonObject }

    private fun JsonObject.strings(key: String): List<String>? = getAsJsonArray(key)?.map { it.asString }

    @Test
    fun theTunTakesOnlyTheAcceptedAppsAndTheAppItself() {
        val run = SingBoxRunConfig.of(
            profile,
            options(access = access(AccessControlMode.ACCEPT_SELECTED, listOf("org.browser"), listOf("x"))),
            "season.box",
        )

        val tun = inbounds(run).first()
        assertEquals(listOf("org.browser", "season.box"), tun.strings("include_package"))
        assertNull(tun.strings("exclude_package"))
    }

    @Test
    fun theTunSparesTheRejectedAppsButNeverTheAppItself() {
        val run = SingBoxRunConfig.of(
            profile,
            options(access = access(AccessControlMode.REJECT_SELECTED, emptyList(), listOf("org.bank", "season.box"))),
            "season.box",
        )

        val tun = inbounds(run).first()
        assertEquals(listOf("org.bank"), tun.strings("exclude_package"))
        assertNull(tun.strings("include_package"))
    }

    @Test
    fun accessControlOffClearsWhatThePackagesListedBefore() {
        val tun = inbounds(SingBoxRunConfig.of(profile, options(), "season.box")).first()

        assertNull(tun.strings("include_package"))
        assertNull(tun.strings("exclude_package"))
    }

    @Test
    fun aVpnRunWithNoTunGetsOne() {
        val run = SingBoxRunConfig.of("""{"outbounds": []}""", options(), "season.box")

        val tun = inbounds(run).single()
        assertEquals("tun", tun.get("type").asString)
        assertEquals(SingBoxRunConfig.TUN_TAG, tun.get("tag").asString)
    }

    @Test
    fun aProxyRunDropsTheTunAndListensOnTheProxyPort() {
        val run = SingBoxRunConfig.of(profile, options(vpn = false, port = 7891), "season.box")

        val types = inbounds(run).map { it.get("type").asString }
        assertFalse("tun" in types)
        val mixed = inbounds(run).last()
        assertEquals("mixed", mixed.get("type").asString)
        assertEquals("127.0.0.1", mixed.get("listen").asString)
        assertEquals(7891, mixed.get("listen_port").asInt)
    }

    @Test
    fun aProxyRunOpensItsProxyPortToTheLanWhenAsked() {
        val run = SingBoxRunConfig.of(profile, options(vpn = false).copy(allowLan = true), "season.box")

        assertEquals("0.0.0.0", inbounds(run).last().get("listen").asString)
    }

    @Test
    fun aProxyRunKeepsTheProfilesOwnProxyInbound() {
        val config = """{"inbounds": [{"type": "socks", "tag": "s", "listen_port": 1080}, {"type": "tun"}]}"""

        val run = SingBoxRunConfig.of(config, options(vpn = false, port = 0), "season.box")

        assertEquals(listOf("socks"), inbounds(run).map { it.get("type").asString })
    }

    @Test
    fun aProxyRunWithNoPortFallsBackToTheDefault() {
        val run = SingBoxRunConfig.of("{}", options(vpn = false, port = 0), "season.box")

        assertEquals(SingBoxRunConfig.DEFAULT_PORT, inbounds(run).single().get("listen_port").asInt)
    }
}
