package com.season.box.common

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** Flutter writes these keys over a channel, so what the store takes is the contract the Dart side codes against. */
class SfaSettingsTest {
    @Test
    fun `a switch takes only a boolean`() {
        assertTrue(SfaSettings.accepts(SfaSettings.ALLOW_BYPASS, true))
        assertTrue(SfaSettings.accepts(SfaSettings.DYNAMIC_NOTIFICATION, false))
        assertFalse(SfaSettings.accepts(SfaSettings.ALLOW_BYPASS, 1))
        assertFalse(SfaSettings.accepts(SfaSettings.ALLOW_BYPASS, null))
    }

    @Test
    fun `the memory limit takes a whole number within the SFA bounds`() {
        assertTrue(SfaSettings.accepts(SfaSettings.OOM_MEMORY_LIMIT_MB, 10))
        assertTrue(SfaSettings.accepts(SfaSettings.OOM_MEMORY_LIMIT_MB, 4096L))
        assertFalse(SfaSettings.accepts(SfaSettings.OOM_MEMORY_LIMIT_MB, 9))
        assertFalse(SfaSettings.accepts(SfaSettings.OOM_MEMORY_LIMIT_MB, 4097))
        assertFalse(SfaSettings.accepts(SfaSettings.OOM_MEMORY_LIMIT_MB, 50.5))
        assertFalse(SfaSettings.accepts(SfaSettings.OOM_MEMORY_LIMIT_MB, "50"))
    }

    @Test
    fun `an unknown key is refused`() {
        assertFalse(SfaSettings.accepts("per_app_managed_list", listOf("a")))
        assertFalse(SfaSettings.accepts("unknown", true))
        assertFalse(SfaSettings.accepts("per_app_managed_excluded", 3))
    }

    @Test
    fun `the excluded count takes only managed apps the builder took`() {
        val managed = setOf("com.tencent.mm", "com.taobao.taobao", "com.eg.android.AlipayGphone")
        val disallowed = listOf("com.tencent.mm", "com.taobao.taobao", "org.example.own", "com.tencent.mm")

        assertEquals(2, SfaSettings.managedExcludedCount(disallowed, managed))
        assertEquals(0, SfaSettings.managedExcludedCount(emptyList(), managed))
        assertEquals(0, SfaSettings.managedExcludedCount(disallowed, emptySet()))
    }
}
