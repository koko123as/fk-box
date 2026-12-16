package com.season.box

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.ServiceConnection
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import com.season.box.common.GlobalState
import com.season.box.common.intent
import com.season.box.core.Core
import com.season.box.service.ManagedService
import com.season.box.service.NetworkObserver
import com.season.box.service.ProxyService
import com.season.box.service.TunEngines
import com.season.box.service.VpnService
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.filterNotNull
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import kotlinx.coroutines.withTimeout
import kotlin.coroutines.resume

object ServiceController {
    internal val runner = ServiceRunner(
        system = createAndroidServiceSystem(),
        log = GlobalState::log,
        onLost = ServiceState.machine::handleBindingLost,
    )

    suspend fun quickSetup(
        initParams: String,
        setupParams: String,
    ): Result<String> {
        // sing-box takes its config from Dart and sets itself up as the tunnel opens.
        if (!TunEngines.concordCarries) return Result.success("")
        return quickSetupConcord(initParams, setupParams)
    }

    private suspend fun quickSetupConcord(
        initParams: String,
        setupParams: String,
    ): Result<String> = runCatching {
        NetworkObserver.start()
        suspendCancellableCoroutine { continuation ->
            Core.quickSetup(initParams, setupParams, SystemCaStore::trusts) { result ->
                continuation.resume(result)
            }
        }
    }}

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

    override fun startListener(): Result<Unit> =
        if (TunEngines.concordCarries) Core.startListener() else Result.success(Unit)

    override fun stopListener() {
        if (TunEngines.concordCarries) Core.stopListener()
    }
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
            isBound = GlobalState.application.bindService(
                intent,
                this@ManagedServiceBinding,
                Context.BIND_AUTO_CREATE,
            )
            check(isBound) { "bindService() failed" }
        }
    }

    override suspend fun service(): ManagedService = withTimeout(CONNECTION_TIMEOUT_MILLIS) {
        serviceState.filterNotNull().first().getOrThrow()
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
