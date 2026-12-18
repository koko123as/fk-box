package com.season.box.common

import android.content.ComponentName

object Components {
    const val PACKAGE_NAME = "com.season.box"

    val mainActivity =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.MainActivity")

    /** The tile, the notification and the app's shortcuts open quick actions through this unexported alias. */
    val quickActionInternal =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.QuickActionInternal")

    val serviceBroadcastReceiver =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.ServiceBroadcastReceiver")

    val bootRestoreReceiver =
        ComponentName(GlobalState.packageName, "${PACKAGE_NAME}.BootRestoreReceiver")
}
