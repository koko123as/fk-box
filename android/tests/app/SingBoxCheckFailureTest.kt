package com.season.box.plugins

import org.junit.Assert.assertEquals
import org.junit.Test

class SingBoxCheckFailureTest {
    @Test
    fun prefixesTheLibboxError() {
        assertEquals("配置检查失败：decode config: unknown field", checkFailure(" decode config: unknown field\n"))
    }

    @Test
    fun keepsAMessageWithoutDetail() {
        assertEquals("配置检查失败", checkFailure(null))
        assertEquals("配置检查失败", checkFailure("  "))
    }
}
