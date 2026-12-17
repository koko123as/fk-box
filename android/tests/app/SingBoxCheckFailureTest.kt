package com.season.box.plugins

import org.junit.Assert.assertEquals
import org.junit.Test

class SingBoxCheckFailureTest {
    @Test
    fun trimsTheLibboxError() {
        assertEquals("decode config: unknown field", checkFailure(" decode config: unknown field\n"))
    }

    @Test
    fun isEmptyWithoutDetail() {
        assertEquals("", checkFailure(null))
        assertEquals("", checkFailure("  "))
    }
}
