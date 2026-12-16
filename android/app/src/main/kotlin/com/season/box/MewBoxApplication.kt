package com.season.box

import android.app.Application
import android.content.Context
import com.season.box.common.GlobalState
import com.season.box.plugins.restoreSingBox

class MewBoxApplication : Application() {
    override fun attachBaseContext(base: Context?) {
        super.attachBaseContext(base)
        GlobalState.init(this)
    }

    override fun onCreate() {
        super.onCreate()
        restoreSingBox(this)
        UsageCollector.launch()
        TileService.syncWithRunState(this)
    }
}
