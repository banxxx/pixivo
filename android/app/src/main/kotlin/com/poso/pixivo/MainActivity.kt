package com.poso.pixivo

import android.os.StatFs
import android.content.Intent
import android.net.Uri
import android.provider.Settings
import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var privacyEnabled = true
    private var privacyPaused = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        applyPrivacy()
    }

    private fun applyPrivacy() {
        if (Build.VERSION.SDK_INT >= 33) {
            // Recents only: foreground screenshots and screen sharing still work.
            setRecentsScreenshotEnabled(!privacyEnabled)
        } else if (privacyEnabled && privacyPaused) {
            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        } else {
            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
    }

    override fun onPause() {
        privacyPaused = true
        applyPrivacy()
        super.onPause()
    }

    override fun onResume() {
        super.onResume()
        privacyPaused = false
        applyPrivacy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.poso.pixivo/album_settings")
            .setMethodCallHandler { call, result ->
                if (call.method != "open") result.notImplemented()
                else try {
                    startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")))
                    result.success(true)
                } catch (_: Exception) { result.success(false) }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.poso.pixivo/privacy")
            .setMethodCallHandler { call, result ->
                if (call.method != "setEnabled") result.notImplemented()
                else {
                    val enabled = call.arguments as? Boolean
                    if (enabled == null) result.error("invalid_argument", "Expected a boolean", null)
                    else {
                        privacyEnabled = enabled
                        applyPrivacy()
                        result.success(null)
                    }
                }
            }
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
