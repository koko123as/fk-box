package com.season.box.service

import com.season.box.common.GlobalState
import com.season.box.common.RunId
import com.season.box.service.models.VpnOptions
import java.util.concurrent.Executor
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicReference

interface RunResources {
    fun startModules()

    fun stopModules()

    /** Null for a service that has none; [failed] ends the run whose Core can no longer carry it. */
    fun openTunnel(options: VpnOptions, failed: (String?) -> Unit): Tunnel?

    fun runFailed(run: RunId, reason: String?)
}

interface Tunnel {
    fun attach()

    fun discard()

    fun detach()
}

/** [end] invalidates the run at once, never waiting for a start in flight, and releases only what it took. */
class ManagedRuns(
    private val resources: RunResources,
    private val releases: Executor = RELEASES,
) {
    private class Run(val id: RunId) {
        var modules = false
        var tunnel: Tunnel? = null
    }

    private val lock = Any()
    private val current = AtomicReference<Run?>()
    private var opened: Run? = null

    fun start(id: RunId, options: VpnOptions, admitted: () -> Boolean) {
        val run = Run(id)
        try {
            synchronized(lock) {
                opened?.let(::release)
                opened = run
                current.set(run)
                resources.startModules()
                run.modules = true
            }
            val tunnel = resources.openTunnel(options) { reason -> fail(run, reason) } ?: return
            synchronized(lock) {
                // Taken before the Core has it: a Core that fails to take the descriptor still
                // leaves the system routing into it, so the failure has to release it too.
                if (current.get() !== run || !admitted()) {
                    tunnel.discard()
                    error("The run ended before its tunnel was handed over")
                }
                run.tunnel = tunnel
                tunnel.attach()
            }
        } catch (error: Exception) {
            current.compareAndSet(run, null)
            synchronized(lock) { release(run) }
            throw error
        }
    }

    fun holds(id: RunId): Boolean = current.get()?.id == id

    fun end(): RunId? {
        val run = current.getAndSet(null) ?: return null
        releaseLater(run)
        return run.id
    }

    private fun fail(run: Run, reason: String?) {
        if (!current.compareAndSet(run, null)) return
        releaseLater(run)
        resources.runFailed(run.id, reason)
    }

    private fun releaseLater(run: Run) = releases.execute {
        runCatching { synchronized(lock) { release(run) } }
            .onFailure { GlobalState.log("Unable to release run ${run.id}: $it") }
    }

    private fun release(run: Run) {
        if (opened === run) {
            opened = null
        }
        try {
            if (run.modules) {
                run.modules = false
                resources.stopModules()
            }
        } finally {
            run.tunnel?.let { tunnel ->
                run.tunnel = null
                tunnel.detach()
            }
        }
    }

    private companion object {
        val RELEASES: Executor = Executors.newSingleThreadExecutor { task ->
            Thread(task, "managed-runs").apply { isDaemon = true }
        }
    }
}
