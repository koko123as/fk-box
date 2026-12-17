package com.season.box

import com.season.box.plugins.AppPlugin
import com.season.box.plugins.BatteryPlugin
import com.season.box.plugins.LinkPlugin
import com.season.box.plugins.ServicePlugin
import com.season.box.plugins.SfaSettingsPlugin
import com.season.box.plugins.SingBoxPlugin
import com.season.box.plugins.WifiSsidPlugin
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.plugins.add(AppPlugin())
        flutterEngine.plugins.add(BatteryPlugin())
        flutterEngine.plugins.add(LinkPlugin())
        flutterEngine.plugins.add(ServicePlugin())
        flutterEngine.plugins.add(SfaSettingsPlugin())
        flutterEngine.plugins.add(SingBoxPlugin())
        flutterEngine.plugins.add(WifiSsidPlugin())
        ServiceState.attachFlutterEngine(flutterEngine)
    }

    override fun onDestroy() {
        flutterEngine?.let(ServiceState::detachFlutterEngine)
        super.onDestroy()
    }
}
