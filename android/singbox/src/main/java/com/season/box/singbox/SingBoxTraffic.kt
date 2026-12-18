package com.season.box.singbox

import android.util.Log
import io.nekohasekai.libbox.CommandClient
import io.nekohasekai.libbox.CommandClientHandler
import io.nekohasekai.libbox.CommandClientOptions
import io.nekohasekai.libbox.ConnectionEvents
import io.nekohasekai.libbox.Libbox
import io.nekohasekai.libbox.LogIterator
import io.nekohasekai.libbox.OutboundGroupItemIterator
import io.nekohasekai.libbox.OutboundGroupIterator
import io.nekohasekai.libbox.StatusMessage
import io.nekohasekai.libbox.StringIterator

/** SFA's `ServiceNotification` status subscription: the rates sing-box measures, once a second. */
internal class SingBoxTraffic(
    private val onRates: (uplink: Long, downlink: Long) -> Unit,
) : CommandClientHandler {
    private val client = CommandClient(
        this,
        CommandClientOptions().also {
            it.addCommand(Libbox.CommandStatus)
            it.statusInterval = STATUS_INTERVAL_NANOS
        },
    )

    fun connect() = client.connect()

    fun disconnect() {
        runCatching { client.disconnect() }
    }

    override fun writeStatus(message: StatusMessage?) {
        val status = message ?: return
        onRates(status.uplink, status.downlink)
    }

    override fun disconnected(message: String?) {
        if (message != null) Log.d(TAG, "status subscription ended: $message")
    }

    override fun connected() {}

    override fun setDefaultLogLevel(level: Int) {}

    override fun clearLogs() {}

    override fun writeLogs(messageList: LogIterator?) {}

    override fun writeGroups(message: OutboundGroupIterator?) {}

    override fun writeOutbounds(message: OutboundGroupItemIterator?) {}

    override fun initializeClashMode(modeList: StringIterator?, currentMode: String?) {}

    override fun updateClashMode(newMode: String?) {}

    override fun writeConnectionEvents(events: ConnectionEvents?) {}

    private companion object {
        const val TAG = "sing-box"
        const val STATUS_INTERVAL_NANOS = 1_000_000_000L
    }
}
