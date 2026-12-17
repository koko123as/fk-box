package com.season.box.service

import java.io.File
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class FilesProviderTest {
    private val root = File("/data/user/0/com.season.box/files")

    @Test
    fun `hides host state files`() {
        assertTrue(isProtectedFilesProviderPath(root, File(root, "database.sqlite")))
        assertTrue(isProtectedFilesProviderPath(root, File(root, "database.sqlite-wal")))
        assertTrue(isProtectedFilesProviderPath(root, File(root, "shared_preferences.json")))
        assertTrue(isProtectedFilesProviderPath(root, File(root, "MewBox.lock")))
        assertTrue(isProtectedFilesProviderPath(root, File("/etc/hosts")))
    }

    @Test
    fun `keeps profiles visible`() {
        assertFalse(isProtectedFilesProviderPath(root, root))
        assertFalse(isProtectedFilesProviderPath(root, File(root, "profiles/1.json")))
    }
}
