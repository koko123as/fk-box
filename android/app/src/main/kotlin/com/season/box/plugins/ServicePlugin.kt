package com.season.box.plugins

import com.season.box.ServiceState
import com.season.box.service.NetworkObserver
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel

class ServicePlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    internal lateinit var serviceChannel: ServiceChannel
        private set
    private lateinit var scope: CoroutineScope

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        scope = CoroutineScope(SupervisorJob() + Dispatchers.Default)
        serviceChannel =
            ServiceChannel(binding.binaryMessenger, ServiceState.machine, scope, onPluginCall = this)
        serviceChannel.reportUsageKept()
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        serviceChannel.detach()
        scope.cancel()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "init" -> {
                NetworkObserver.start()
                result.success("")
            }

            else -> result.notImplemented()
        }
    }
}
