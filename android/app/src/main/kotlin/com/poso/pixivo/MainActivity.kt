package com.poso.pixivo

import android.os.StatFs
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.poso.pixivo/app_info")
            .setMethodCallHandler { call, result ->
                if (call.method != "version") result.notImplemented()
                else try {
                    val info = packageManager.getPackageInfo(packageName, 0)
                    val code = if (android.os.Build.VERSION.SDK_INT >= 28) info.longVersionCode else info.versionCode.toLong()
                    result.success(mapOf("version" to info.versionName, "build" to code.toString()))
                } catch (_: Exception) { result.error("version_unavailable", "Version unavailable", null) }
            }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.poso.pixivo/storage"
        ).setMethodCallHandler { call, result ->
            if (call.method != "availableBytes") {
                result.notImplemented()
            } else {
                try {
                    result.success(StatFs(filesDir.absolutePath).availableBytes)
                } catch (_: Exception) {
                    result.error("storage_unavailable", "Storage information unavailable", null)
                }
            }
        }
    }
}
