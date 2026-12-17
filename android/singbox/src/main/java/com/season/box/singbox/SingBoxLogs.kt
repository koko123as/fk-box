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

/** [level] counts as sing-box's does, from panic (0) to trace (6). */
data class SingBoxLogLine(val level: Int, val message: String) {
    val isWarning: Boolean
        get() = level <= LEVEL_WARN

    companion object {
        const val LEVEL_ERROR = 2
        const val LEVEL_WARN = 3
        const val LEVEL_INFO = 4
        const val LEVEL_DEBUG = 5
    }
}

/** SFA's log screen subscription, held by the service; libbox answers it only while a service runs. */
internal class SingBoxLogs(
    private val toLogcat: Boolean,
    private val onLines: (List<SingBoxLogLine>) -> Unit,
) : CommandClientHandler {
    private val client = CommandClient(
        this,
        CommandClientOptions().also { it.addCommand(Libbox.CommandLog) },
    )

    fun connect() = client.connect()

    fun disconnect() {
        runCatching { client.disconnect() }
    }

    override fun writeLogs(messageList: LogIterator?) {
        val iterator = messageList ?: return
        val lines = buildList {
            while (iterator.hasNext()) {
                val entry = iterator.next() ?: continue
                add(SingBoxLogLine(entry.level, stripAnsi(entry.message.orEmpty())))
            }
        }
        if (lines.isEmpty()) return
        if (toLogcat) lines.forEach { Log.println(priorityOf(it.level), TAG, it.message) }
        onLines(lines)
    }

    override fun disconnected(message: String?) {
        if (message != null) Log.d(TAG, "log subscription ended: $message")
    }

    override fun connected() {}

    override fun setDefaultLogLevel(level: Int) {}

    override fun clearLogs() {}

    override fun writeStatus(message: StatusMessage?) {}

    override fun writeGroups(message: OutboundGroupIterator?) {}

    override fun writeOutbounds(message: OutboundGroupItemIterator?) {}

    override fun initializeClashMode(modeList: StringIterator?, currentMode: String?) {}

    override fun updateClashMode(newMode: String?) {}

    override fun writeConnectionEvents(events: ConnectionEvents?) {}

    companion object {
        private const val TAG = "sing-box"
        private val ANSI = Regex("\u001B\\[[0-9;]*m")

        fun stripAnsi(message: String): String = message.replace(ANSI, "")

        fun priorityOf(level: Int): Int = when (level) {
            in Int.MIN_VALUE..SingBoxLogLine.LEVEL_ERROR -> Log.ERROR
            SingBoxLogLine.LEVEL_WARN -> Log.WARN
            SingBoxLogLine.LEVEL_INFO -> Log.INFO
            SingBoxLogLine.LEVEL_DEBUG -> Log.DEBUG
            else -> Log.VERBOSE
        }
    }
}
