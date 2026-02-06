package com.example.remainder_nst

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log
import io.flutter.plugin.common.MethodChannel

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        Log.d("BootReceiver", "Boot completed received: ${intent.action}")
        
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            "android.intent.action.QUICKBOOT_POWERON",
            "com.htc.intent.action.QUICKBOOT_POWERON" -> {
                val flutterIntent = Intent(context, MainActivity::class.java)
                flutterIntent.flags = Intent.FLAG_ACTIVITY_NEW_TASK
                flutterIntent.putExtra("BOOT_COMPLETED", true)
                context.startActivity(flutterIntent)
                
                Log.d("BootReceiver", "Started app to reschedule notifications")
            }
        }
    }
}
