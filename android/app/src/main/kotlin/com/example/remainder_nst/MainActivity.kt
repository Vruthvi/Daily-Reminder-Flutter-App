package com.example.remainder_nst

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.TimeZone
import android.os.Bundle
import android.util.Log
import android.content.Context
import android.content.Intent

class MainActivity : FlutterActivity() {
  private val timezoneChannelName = "remainder_nst/timezone"
  private val serviceChannelName = "remainder_nst/service"

  override fun onCreate(savedInstanceState: Bundle?) {
    super.onCreate(savedInstanceState)
    
    // Check if app was started due to boot completion
    if (intent.getBooleanExtra("BOOT_COMPLETED", false)) {
      Log.d("MainActivity", "App started from boot - will reschedule notifications")
      // Store a flag to indicate boot completion
      val prefs = getSharedPreferences("remainder_prefs", Context.MODE_PRIVATE)
      prefs.edit().putBoolean("boot_completed", true).apply()
    }
  }

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)

    // Timezone channel
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, timezoneChannelName)
      .setMethodCallHandler { call, result ->
        when (call.method) {
          "getLocalTimezone" -> result.success(TimeZone.getDefault().id)
          "wasBootCompleted" -> {
            val prefs = getSharedPreferences("remainder_prefs", Context.MODE_PRIVATE)
            val bootCompleted = prefs.getBoolean("boot_completed", false)
            if (bootCompleted) {
              // Clear the flag after reading
              prefs.edit().remove("boot_completed").apply()
            }
            result.success(bootCompleted)
          }
          else -> result.notImplemented()
        }
      }

    // Service channel
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, serviceChannelName)
      .setMethodCallHandler { call, result ->
        when (call.method) {
          "startService" -> {
            try {
              val serviceIntent = Intent(this, com.example.remainder_nst.NotificationService::class.java)
              serviceIntent.action = "START_SERVICE"
              startForegroundService(serviceIntent)
              result.success(true)
            } catch (e: Exception) {
              Log.e("MainActivity", "Failed to start service", e)
              result.error("SERVICE_ERROR", e.message, null)
            }
          }
          "stopService" -> {
            try {
              val serviceIntent = Intent(this, com.example.remainder_nst.NotificationService::class.java)
              serviceIntent.action = "STOP_SERVICE"
              stopService(serviceIntent)
              result.success(true)
            } catch (e: Exception) {
              Log.e("MainActivity", "Failed to stop service", e)
              result.error("SERVICE_ERROR", e.message, null)
            }
          }
          else -> result.notImplemented()
        }
      }
  }
}
