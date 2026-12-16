package com.season.box.plugins

import org.junit.Assert.assertEquals
import org.junit.Test

class SingBoxStatusTest {
    @Test
    fun carriesTheKeysDartReads() {
        assertEquals(
            mapOf("available" to true, "selected" to true, "running" to false),
            singBoxStatus(available = true, selected = true, running = false),
        )
    }
}
