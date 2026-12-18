package com.season.box

import org.junit.Assert.assertEquals
import org.junit.Test
import org.w3c.dom.Element
import java.io.File
import javax.xml.parsers.DocumentBuilderFactory

class QuickActionManifestTest {
    private val android = "http://schemas.android.com/apk/res/android"

    private fun component(tag: String, name: String): Element {
        val factory = DocumentBuilderFactory.newInstance().apply { isNamespaceAware = true }
        val manifest = factory.newDocumentBuilder().parse(File("src/main/AndroidManifest.xml"))
        val nodes = manifest.getElementsByTagName(tag)
        return (0 until nodes.length).map { nodes.item(it) as Element }
            .single { it.getAttributeNS(android, "name") == name }
    }

    @Test
    fun `the app's own quick actions go through an alias no other app can start`() {
        val alias = component("activity-alias", ".QuickActionInternal")

        assertEquals("false", alias.getAttributeNS(android, "exported"))
        assertEquals(".QuickActionActivity", alias.getAttributeNS(android, "targetActivity"))
    }

    @Test
    fun `automation apps keep the exported quick actions`() {
        val activity = component("activity", ".QuickActionActivity")

        assertEquals("true", activity.getAttributeNS(android, "exported"))
    }

    @Test
    fun `a repeated or locked-screen action reuses one instance instead of running again`() {
        val activity = component("activity", ".QuickActionActivity")

        assertEquals("singleTask", activity.getAttributeNS(android, "launchMode"))
        assertEquals(true, activity.hasAttributeNS(android, "taskAffinity"))
        assertEquals("", activity.getAttributeNS(android, "taskAffinity"))
        val changes = activity.getAttributeNS(android, "configChanges").split('|').toSet()
        assertEquals(true, changes.containsAll(setOf("orientation", "screenSize", "screenLayout", "uiMode")))
    }
}
