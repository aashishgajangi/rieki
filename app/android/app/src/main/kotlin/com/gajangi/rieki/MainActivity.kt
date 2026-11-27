package com.gajangi.rieki

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // The owner's cloud login (lib/sync/android_login.dart), only when asked.
        OwnerLoginChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        // Wi-Fi sync in the background (lib/sync/keep_alive.dart).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "rieki/keep_alive").setMethodCallHandler { call, result ->
            val service = Intent(this, SyncKeepAliveService::class.java)
            when (call.method) {
                "start" -> {
                    // The notification is shown only with this permission (Android 13+);
                    // the service runs either way.
                    if (Build.VERSION.SDK_INT >= 33 &&
                        checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 47)
                    }
                    service.putExtra("business", call.argument<String>("business"))
                    service.putExtra("devices", call.argument<String>("devices"))
                    try {
                        if (Build.VERSION.SDK_INT >= 26) startForegroundService(service) else startService(service)
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                // A phone's own name for new devices: "Pixel 6a", not "Phone".
                "model" -> {
                    val m = Build.MODEL ?: ""
                    val maker = Build.MANUFACTURER ?: ""
                    result.success(if (m.isEmpty() || m.startsWith(maker, ignoreCase = true) || maker.equals("Google", true)) m else "$maker $m")
                }
                "stop" -> {
                    stopService(service)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }
}
