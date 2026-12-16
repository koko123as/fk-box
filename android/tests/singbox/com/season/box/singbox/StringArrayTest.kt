package com.season.box.singbox

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Test

class StringArrayTest {
    @Test
    fun iteratesEveryItemOnce() {
        val array = StringArray(listOf("a", "b"))

        assertEquals(2, array.len())
        assertEquals(listOf("a", "b"), array.toList())
        assertFalse(array.hasNext())
    }

    @Test
    fun emptyArrayHasNothingToIterate() {
        assertEquals(emptyList<String>(), StringArray(emptyList()).toList())
    }
}
