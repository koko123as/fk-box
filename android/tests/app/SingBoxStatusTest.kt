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

    @Test
    fun aStatusReadBeforeOneAlreadyToldIsDropped() {
        val reports = StatusReports()
        val told = mutableListOf<Boolean>()
        val stopped = reports.tag()
        val started = reports.tag()

        reports.tell(started, singBoxStatus(true, true, running = true)) { told += it.getValue("running") }
        reports.tell(stopped, singBoxStatus(true, true, running = false)) { told += it.getValue("running") }

        assertEquals(listOf(true), told)
    }

    @Test
    fun statusesToldInTheirOrderAllArrive() {
        val reports = StatusReports()
        val told = mutableListOf<Boolean>()

        reports.tell(reports.tag(), singBoxStatus(true, true, running = true)) { told += it.getValue("running") }
        reports.tell(reports.tag(), singBoxStatus(true, true, running = false)) { told += it.getValue("running") }

        assertEquals(listOf(true, false), told)
    }
}
