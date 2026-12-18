package com.season.box.singbox

import android.util.Log
import org.junit.Assert.assertEquals
import org.junit.Test

class SingBoxLogsTest {
    @Test
    fun dropsTheColorsSingBoxWritesOnAndroid() {
        assertEquals(
            "ERROR initialize rule-set[3]: initial rule-set: geosite-cn: timeout",
            SingBoxLogs.stripAnsi("\u001B[31mERROR\u001B[0m initialize rule-set[3]: initial rule-set: geosite-cn: timeout"),
        )
    }

    @Test
    fun mapsSingBoxLevelsToLogcatPriorities() {
        assertEquals(listOf(Log.ERROR, Log.ERROR, Log.ERROR), (0..2).map { SingBoxLogs.priorityOf(it) })
        assertEquals(Log.WARN, SingBoxLogs.priorityOf(SingBoxLogLine.LEVEL_WARN))
        assertEquals(Log.INFO, SingBoxLogs.priorityOf(4))
        assertEquals(Log.DEBUG, SingBoxLogs.priorityOf(5))
        assertEquals(Log.VERBOSE, SingBoxLogs.priorityOf(6))
    }

    @Test
    fun warningsAndWorseAreTheNotableLines() {
        assertEquals(listOf(true, true, false), listOf(2, 3, 4).map { SingBoxLogLine(it, "").isWarning })
    }
}
