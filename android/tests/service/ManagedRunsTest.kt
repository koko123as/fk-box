package com.season.box.service

import com.season.box.common.AccessControlMode
import com.season.box.common.RunId
import com.season.box.service.models.AccessControlProps
import com.season.box.service.models.VpnOptions
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicReference
import kotlin.concurrent.thread

private val options = VpnOptions(
    enable = true,
    port = 7890,
    accessControlProps = AccessControlProps(
        enable = false,
        mode = AccessControlMode.ACCEPT_SELECTED,
        acceptList = emptyList(),
        rejectList = emptyList(),
    ),
)

private class Resources : RunResources {
    val events = mutableListOf<String>()
    var failAttach = false
    var duringOpen: () -> Unit = {}
    var duringAttach: () -> Unit = {}
    var failed: (String?) -> Unit = {}

    override fun startModules() {
        events += "modules up"
    }

    override fun stopModules() {
        events += "modules down"
    }

    override fun runFailed(run: RunId, reason: String?) {
        events += "run ${run.serial} failed" + reason?.let { ": $it" }.orEmpty()
    }

    override fun openTunnel(options: VpnOptions, failed: (String?) -> Unit): Tunnel {
        this.failed = failed
        duringOpen()
        return object : Tunnel {
            override fun attach() {
                events += "attach"
                duringAttach()
                check(!failAttach) { "the core is not running" }
            }

            override fun discard() {
                events += "discard"
            }

            override fun detach() {
                events += "detach"
            }
        }
    }
}

class ManagedRunsTest {
    private val resources = Resources()
    private val runs = ManagedRuns(resources) { it.run() }
    private val releases = ArrayDeque<Runnable>()
    private val deferred = ManagedRuns(resources) { releases.addLast(it) }

    private fun start(serial: Long, admitted: () -> Boolean = { true }) =
        runs.start(RunId(1, serial), options, admitted)

    @Test
    fun `a Core that fails to take the tunnel still has it detached`() {
        resources.failAttach = true

        val error = runCatching { start(1) }.exceptionOrNull()

        assertTrue(error is IllegalStateException)
        assertEquals(listOf("modules up", "attach", "modules down", "detach"), resources.events)
        assertNull(runs.end())
    }

    @Test
    fun `an end releases that run once and names it`() {
        start(1)

        assertTrue(runs.holds(RunId(1, 1)))
        assertEquals(RunId(1, 1), runs.end())
        assertFalse(runs.holds(RunId(1, 1)))
        assertNull(runs.end())
        assertEquals(listOf("modules up", "attach", "modules down", "detach"), resources.events)
    }

    @Test
    fun `a new run releases what the previous one still held before taking its own`() {
        start(1)
        start(2)

        assertEquals(
            listOf("modules up", "attach", "modules down", "detach", "modules up", "attach"),
            resources.events,
        )
        assertFalse(runs.holds(RunId(1, 1)))
        assertEquals(RunId(1, 2), runs.end())
    }

    @Test
    fun `a run no longer wanted discards its tunnel and never attaches it`() {
        val error = runCatching { start(1) { false } }.exceptionOrNull()

        assertTrue(error is IllegalStateException)
        assertEquals(listOf("modules up", "discard", "modules down"), resources.events)
    }

    @Test
    fun `a run ended while its tunnel opens discards it whatever the caller wants`() {
        resources.duringOpen = { runs.end() }

        val error = runCatching { start(1) }.exceptionOrNull()

        assertTrue(error is IllegalStateException)
        assertEquals(listOf("modules up", "modules down", "discard"), resources.events)
    }

    @Test
    fun `an end leaves the release to its executor`() {
        deferred.start(RunId(1, 1), options) { true }

        assertEquals(RunId(1, 1), deferred.end())
        assertFalse(deferred.holds(RunId(1, 1)))
        assertEquals(listOf("modules up", "attach"), resources.events)

        releases.removeFirst().run()
        assertEquals(listOf("modules up", "attach", "modules down", "detach"), resources.events)
        assertNull(deferred.end())
    }

    @Test
    fun `an end returns while a start is still attaching`() {
        val attaching = CountDownLatch(1)
        val proceed = CountDownLatch(1)
        resources.duringAttach = {
            attaching.countDown()
            proceed.await(5, TimeUnit.SECONDS)
        }
        val starting = thread { runCatching { deferred.start(RunId(1, 1), options) { true } } }
        assertTrue(attaching.await(5, TimeUnit.SECONDS))

        val ended = AtomicReference<RunId?>()
        val ending = thread { ended.set(deferred.end()) }
        ending.join(5_000)
        val returned = !ending.isAlive
        proceed.countDown()
        starting.join(5_000)

        assertTrue(returned)
        assertEquals(RunId(1, 1), ended.get())
        releases.removeFirst().run()
        assertEquals(listOf("modules up", "attach", "modules down", "detach"), resources.events)
    }

    @Test
    fun `a Core that can no longer carry its run ends and reports it once`() {
        start(1)

        resources.failed("initial rule-set: geosite-cn: timeout")
        resources.failed(null)

        assertFalse(runs.holds(RunId(1, 1)))
        assertNull(runs.end())
        assertEquals(
            listOf("modules up", "attach", "modules down", "detach", "run 1 failed: initial rule-set: geosite-cn: timeout"),
            resources.events,
        )
    }

    @Test
    fun `a failure after its run ended reports nothing`() {
        start(1)
        runs.end()

        resources.failed(null)

        assertEquals(listOf("modules up", "attach", "modules down", "detach"), resources.events)
    }

    @Test
    fun `a failure of the previous run leaves the next one running`() {
        start(1)
        val previous = resources.failed
        start(2)

        previous(null)

        assertTrue(runs.holds(RunId(1, 2)))
        assertFalse(resources.events.any { it.endsWith("failed") })
    }
}
