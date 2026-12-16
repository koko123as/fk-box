package com.season.box.service

import org.junit.After
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class TunEnginesTest {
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
        TunEngines.selected = TunEngine { _, _ -> error("not opened in this test") }

        assertFalse(TunEngines.concordCarries)
    }
}
