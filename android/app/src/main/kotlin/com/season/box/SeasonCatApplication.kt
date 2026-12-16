package com.season.box

import android.app.Application
import android.content.Context
import com.season.box.common.GlobalState

class SeasonCatApplication : Application() {
    override fun attachBaseContext(base: Context?) {
        super.attachBaseContext(base)
        GlobalState.init(this)
    }

    override fun onCreate() {
        super.onCreate()
        UsageCollector.launch()
        TileService.syncWithRunState(this)
    }
}
