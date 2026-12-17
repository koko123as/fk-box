package com.season.box.plugins

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.OpenableColumns
import com.season.box.common.Components
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry
import java.io.File

class LinkPlugin : FlutterPlugin, MethodChannel.MethodCallHandler, ActivityAware,
    PluginRegistry.NewIntentListener, ActivityPluginBinding.OnSaveInstanceStateListener {
    private lateinit var channel: MethodChannel

    private val pending = mutableListOf<String>()

    private var taken = false

    private var activityBinding: ActivityPluginBinding? = null

    private var launchIntent: Intent? = null

    private lateinit var context: Context

    private val main = Handler(Looper.getMainLooper())

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "${Components.PACKAGE_NAME}/link")
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "takeLinks" -> {
                taken = true
                result.success(pending.toList())
                pending.clear()
            }

            "decodeProfile" -> {
                val path = call.arguments as? String
                if (path == null) {
                    result.error("invalid_path", "no path to decode", null)
                    return
                }
                Thread({
                    val decoded = runCatching { decodeImportedProfile(File(path)) }
                    main.post {
                        decoded.fold(
                            onSuccess = { result.success(it) },
                            onFailure = { result.error("decode_failed", it.message, null) },
                        )
                    }
                }, "link-decode").start()
            }

            else -> result.notImplemented()
        }
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        attach(binding)
        launchIntent = binding.activity.intent
    }

    override fun onSaveInstanceState(bundle: Bundle) {}

    // Only an activity Android rebuilds after its process died gets saved state,
    // and it comes back with the intent that first opened it.
    override fun onRestoreInstanceState(bundle: Bundle?) {
        val intent = launchIntent ?: return
        launchIntent = null
        if (bundle == null) {
            receive(intent)
        }
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        attach(binding)
    }

    override fun onDetachedFromActivityForConfigChanges() = detach()

    override fun onDetachedFromActivity() = detach()

    override fun onNewIntent(intent: Intent): Boolean = receive(intent)

    private fun attach(binding: ActivityPluginBinding) {
        detach()
        activityBinding = binding
        binding.addOnNewIntentListener(this)
        binding.addOnSaveStateListener(this)
    }

    private fun detach() {
        activityBinding?.removeOnNewIntentListener(this)
        activityBinding?.removeOnSaveStateListener(this)
        activityBinding = null
    }

    // Recents relaunches an activity with the intent that first opened it.
    private fun receive(intent: Intent?): Boolean {
        if (intent?.action != Intent.ACTION_VIEW ||
            intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        ) {
            return false
        }
        val data = intent.data ?: return false
        if (data.scheme == "content" || data.scheme == "file") {
            Thread({
                val file = runCatching { copyToCache(data) }.getOrNull()
                if (file != null) main.post { deliver(Uri.fromFile(file).toString()) }
            }, "link-file").start()
            return true
        }
        deliver(data.toString())
        return true
    }

    /** A file another app opens with MewBox, kept where Dart can read it; the name keeps its extension. */
    private fun copyToCache(uri: Uri): File {
        val name = displayName(uri)?.replace(UNSAFE_NAME, "_")?.takeIf { it.isNotBlank() } ?: "import"
        val dir = File(context.cacheDir, IMPORT_DIR).apply {
            deleteRecursively()
            mkdirs()
        }
        val target = File(dir, name)
        val input = context.contentResolver.openInputStream(uri) ?: error("unable to open $uri")
        input.use { source ->
            target.outputStream().use { sink ->
                val copied = source.copyTo(sink)
                if (copied > MAX_IMPORT_BYTES) error("$uri is too large to import")
            }
        }
        return target
    }

    private fun displayName(uri: Uri): String? {
        if (uri.scheme == "file") return uri.lastPathSegment
        return runCatching {
            context.contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
                ?.use { cursor -> if (cursor.moveToFirst()) cursor.getString(0) else null }
        }.getOrNull() ?: uri.lastPathSegment
    }

    /** Only a file [copyToCache] wrote is read, so Dart cannot have libbox open anything else. */
    private fun decodeImportedProfile(file: File): Map<String, Any?> {
        val dir = File(context.cacheDir, IMPORT_DIR).canonicalFile
        require(file.canonicalFile.parentFile == dir) { "not an imported file" }
        return decodeSingBoxProfile(file.readBytes())
    }

    private companion object {
        const val IMPORT_DIR = "import"
        const val MAX_IMPORT_BYTES = 64L * 1024 * 1024
        val UNSAFE_NAME = Regex("[/\\\\:*?\"<>|]")
    }

    private fun deliver(link: String) {
        if (!taken) {
            pending.add(link)
            return
        }
        channel.invokeMethod("link", link, object : MethodChannel.Result {
            override fun success(result: Any?) {}

            override fun error(code: String, message: String?, details: Any?) {
                pending.add(link)
            }

            override fun notImplemented() {
                pending.add(link)
            }
        })
    }
}
