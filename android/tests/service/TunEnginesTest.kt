package com.season.box.service

import android.app.Service
import com.season.box.service.models.VpnOptions
import org.junit.After
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import android.net.VpnService as SystemVpnService

class TunEnginesTest {
    private val engine = object : TunEngine {
        override fun open(service: SystemVpnService, options: VpnOptions): Tunnel = error("not opened in this test")

        override fun openProxy(service: Service, options: VpnOptions): Tunnel = error("not opened in this test")
    }

    @After
    fun reset() {
        TunEngines.selected = null
    }

    @Test
    fun concordCarriesTheRunWithNoEngineSelected() {
        TunEngines.selected = null

        assertTrue(TunEngines.concordCarries)
    }

    @Test
    fun aSelectedEngineTakesTheRunFromConcord() {
        TunEngines.selected = engine

        assertFalse(TunEngines.concordCarries)
    }
}
