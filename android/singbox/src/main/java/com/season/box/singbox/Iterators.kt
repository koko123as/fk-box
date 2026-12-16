package com.season.box.singbox

import io.nekohasekai.libbox.NetworkInterfaceIterator
import io.nekohasekai.libbox.StringIterator
import io.nekohasekai.libbox.NetworkInterface as LibboxNetworkInterface

class StringArray(private val items: List<String>) : StringIterator {
    private var index = 0

    override fun len(): Int = items.size

    override fun hasNext(): Boolean = index < items.size

    override fun next(): String = items[index++]
}

internal class InterfaceArray(private val items: Iterator<LibboxNetworkInterface>) : NetworkInterfaceIterator {
    override fun hasNext(): Boolean = items.hasNext()

    override fun next(): LibboxNetworkInterface = items.next()
}

fun StringIterator.toList(): List<String> = buildList {
    while (hasNext()) add(next())
}
