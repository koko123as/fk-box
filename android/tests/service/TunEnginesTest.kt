package com.season.box.service

import android.app.Service
import com.season.box.service.models.VpnOptions
import org.junit.After
import org.junit.Assert.assertSame
import org.junit.Assert.assertThrows
import org.junit.Test
import android.net.VpnService as SystemVpnService

class TunEnginesTest {
    private val engine = object : TunEngine {
        override fun open(service: SystemVpnService, options: VpnOptions, failed: (String?) -> Unit): Tunnel =
            error("not opened in this test")

        override fun openProxy(service: Service, options: VpnOptions, failed: (String?) -> Unit): Tunnel =
            error("not opened in this test")
    }

    @After
    fun reset() {
        TunEngines.selected = null
    }

    @Test
    fun aBuildWithoutAnEngineRefusesTheRun() {
        TunEngines.selected = null

        assertThrows(IllegalStateException::class.java) { TunEngines.require() }
    }

    @Test
    fun theSelectedEngineCarriesTheRun() {
        TunEngines.selected = engine

        assertSame(engine, TunEngines.require())
    }
}
