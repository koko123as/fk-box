package com.season.box.service

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class ForegroundStartsTest {
    private val name = "com.season.box.service.ForegroundStartsTest.Service"

    @Test
    fun aStartIsPendingUntilTheServiceAnswersIt() {
        ForegroundStarts.requested(name)
        assertTrue(ForegroundStarts.isPending(name))

        ForegroundStarts.answered(name)
        assertFalse(ForegroundStarts.isPending(name))
    }

    @Test
    fun aStopAskedForWhileAStartIsPendingKeepsTheServiceOwingBoth() {
        ForegroundStarts.requested(name)
        ForegroundStarts.requested(name)

        ForegroundStarts.answered(name)
        assertTrue(ForegroundStarts.isPending(name))

        ForegroundStarts.answered(name)
        assertFalse(ForegroundStarts.isPending(name))
    }

    @Test
    fun anAnswerWithNoStartLeavesNothingPending() {
        ForegroundStarts.answered(name)
        ForegroundStarts.requested(name)
        ForegroundStarts.answered(name)

        assertFalse(ForegroundStarts.isPending(name))
    }
}
