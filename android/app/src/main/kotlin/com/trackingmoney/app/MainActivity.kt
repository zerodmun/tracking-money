package com.trackingmoney.app

import android.content.Intent
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var sqliteBridge: SqliteBridge? = null
    private var fileBridge: FileBridge? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        sqliteBridge = SqliteBridge(applicationContext)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.trackingmoney.app/sqlite"
        ).setMethodCallHandler(sqliteBridge)

        fileBridge = FileBridge(this)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.trackingmoney.app/files"
        ).setMethodCallHandler(fileBridge)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.trackingmoney.app/theme"
        ).setMethodCallHandler { call, result ->
            if (call.method == "getDynamicAccentColor") {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    val accent = resources.getColor(android.R.color.system_accent1_500, theme)
                    result.success(accent)
                } else {
                    result.success(null)
                }
            } else {
                result.notImplemented()
            }
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (fileBridge?.handleActivityResult(requestCode, resultCode, data) == true) {
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onDestroy() {
        sqliteBridge?.dispose()
        super.onDestroy()
    }
}
