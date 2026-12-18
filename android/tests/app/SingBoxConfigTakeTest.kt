package com.season.box.plugins

import org.junit.Assert.assertEquals
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test

class SingBoxConfigTakeTest {
    private val events = mutableListOf<String>()
    private val reloadFailure = IllegalStateException("start inbound/tun[tun-in]: busy")
    private var failReload = false

    private val run = object : CarriedRun {
        override fun reload(config: String) {
            events += "reload $config"
            if (failReload) throw reloadFailure
        }

        override fun fail(reason: String?) {
            events += "fail $reason"
        }
    }

    private fun take(config: String, run: CarriedRun?, refusal: String? = null) =
        runCatching { takeConfig(config, run, { refusal }) { events += "keep $it" } }

    @Test
    fun `a config the run takes is kept once it runs`() {
        assertTrue(take("b", run).isSuccess)

        assertEquals(listOf("reload b", "keep b"), events)
    }

    @Test
    fun `with no run a config libbox accepts is kept`() {
        assertTrue(take("b", null).isSuccess)

        assertEquals(listOf("keep b"), events)
    }

    @Test
    fun `a config libbox refuses ends the run before any reload and is not kept`() {
        val error = take("b", run, refusal = "decode config: unknown field").exceptionOrNull()

        assertTrue(error is SingBoxConfigException)
        assertEquals("decode config: unknown field", error?.message)
        assertEquals(listOf("fail decode config: unknown field"), events)
    }

    @Test
    fun `with no run a config libbox refuses is only reported`() {
        val error = take("b", null, refusal = "decode config: unknown field").exceptionOrNull()

        assertTrue(error is SingBoxConfigException)

        assertEquals(emptyList<String>(), events)
    }

    @Test
    fun `a reload that fails ends the run and keeps the config it last ran`() {
        failReload = true

        val error = take("b", run).exceptionOrNull()

        assertSame(reloadFailure, error)
        assertEquals(listOf("reload b", "fail start inbound/tun[tun-in]: busy"), events)
    }
}
