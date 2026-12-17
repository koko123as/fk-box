package com.season.box

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.ServiceConnection
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import com.season.box.common.GlobalState
import com.season.box.common.intent
import com.season.box.service.EXTRA_APP_START
import com.season.box.service.ManagedService
import com.season.box.service.ProxyService
import com.season.box.service.VpnService
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.filterNotNull
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.withContext
import kotlinx.coroutines.withTimeout

object ServiceController {
    internal val runner = ServiceRunner(
        system = createAndroidServiceSystem(),
        log = GlobalState::log,
        onLost = ServiceState.machine::handleBindingLost,
    )

    // sing-box takes its config from Dart and sets itself up as the tunnel opens.
    @Suppress("UNUSED_PARAMETER", "RedundantSuspendModifier")
    suspend fun quickSetup(
        initParams: String,
        setupParams: String,
    ): Result<String> = Result.success("")
}

private fun createAndroidServiceSystem(): ServiceSystem = object : ServiceSystem {
    override suspend fun bind(mode: ServiceMode, onLost: (String) -> Unit): ServiceBinding {
        val intent = when (mode) {
            ServiceMode.VPN -> VpnService::class.intent
            ServiceMode.PROXY -> ProxyService::class.intent
        }
        return ManagedServiceBinding(intent, onLost).also { it.bind() }
    }

    override fun stopServices() {
        listOf(VpnService::class.intent, ProxyService::class.intent).forEach { intent ->
            runCatching { GlobalState.application.stopService(intent) }
                .onFailure { error ->
                    GlobalState.log("Unable to stop ${intent.component?.className}: $error")
                }
        }
    }

    // The engine listens once its tunnel or proxy opens.
    override fun startListener(): Result<Unit> = Result.success(Unit)

    override fun stopListener() = Unit
}

private class ManagedServiceBinding(
    private val intent: Intent,
    private val onDisconnected: (String) -> Unit,
) : ServiceConnection, ServiceBinding {
    private val serviceState = MutableStateFlow<Result<ManagedService>?>(null)
    private var isBound = false

    suspend fun bind() {
        withContext(Dispatchers.Main.immediate) {
            serviceState.value = null
            startInForeground()
            isBound = GlobalState.application.bindService(
                intent,
                this@ManagedServiceBinding,
                Context.BIND_AUTO_CREATE,
            )
            if (!isBound) {
                stopStarted()
                error("bindService() failed")
            }
        }
    }

    private fun startInForeground() {
        val start = Intent(intent).putExtra(EXTRA_APP_START, true)
        runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                GlobalState.application.startForegroundService(start)
            } else {
                GlobalState.application.startService(start)
            }
        }.onFailure { GlobalState.log("Unable to start ${intent.component?.className} in the foreground: $it") }
    }

    private fun stopStarted() {
        runCatching { GlobalState.application.stopService(intent) }
    }

    override suspend fun service(): ManagedService = try {
        withTimeout(CONNECTION_TIMEOUT_MILLIS) {
            serviceState.filterNotNull().first().getOrThrow()
        }
    } catch (error: Exception) {
        if (serviceState.value?.isSuccess != true) stopStarted()
        throw error
    }

    override fun connectedService(): ManagedService? = serviceState.value?.getOrNull()

    override fun unbind() {
        serviceState.value = null
        if (!isBound) return
        isBound = false
        mainHandler.post {
            runCatching { GlobalState.application.unbindService(this) }
                .onFailure { GlobalState.log("Unable to unbind background service: $it") }
        }
    }

    override fun onServiceConnected(name: ComponentName?, binder: IBinder?) {
        runCatching {
            when (binder) {
                is VpnService.LocalBinder -> binder.service
                is ProxyService.LocalBinder -> binder.service
                null -> error("Binder is empty")
                else -> error("Unsupported service binder: ${binder.javaClass.name}")
            }
        }.onSuccess { service ->
            serviceState.value = Result.success(service)
        }.onFailure { error ->
            disconnect(error.message.orEmpty())
        }
    }

    override fun onServiceDisconnected(name: ComponentName?) {
        disconnect("Service disconnected")
    }

    override fun onBindingDied(name: ComponentName?) {
        disconnect("Service binding died")
    }

    override fun onNullBinding(name: ComponentName?) {
        disconnect("Service returned an empty binder")
    }

    private fun disconnect(message: String) {
        serviceState.value = Result.failure(IllegalStateException(message))
        onDisconnected(message)
    }

    private companion object {
        const val CONNECTION_TIMEOUT_MILLIS = 5_000L
        val mainHandler by lazy { Handler(Looper.getMainLooper()) }
    }
}
