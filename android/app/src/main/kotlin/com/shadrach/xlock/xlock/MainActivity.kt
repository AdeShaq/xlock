package com.shadrach.xlock.xlock

import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.provider.Settings
import androidx.annotation.NonNull
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterFragmentActivity() {
    private val CHANNEL = "com.shadrach.xlock/dnd"

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            val notificationManager = applicationContext.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            
            if (call.method == "isGranted") {
                result.success(notificationManager.isNotificationPolicyAccessGranted)
            } else if (call.method == "gotoSettings") {
                val intent = Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS)
                intent.flags = Intent.FLAG_ACTIVITY_NEW_TASK
                applicationContext.startActivity(intent)
                result.success(true)
            } else if (call.method == "setInterruptionFilterNone") {
                if (notificationManager.isNotificationPolicyAccessGranted) {
                    notificationManager.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_NONE)
                    result.success(true)
                } else {
                    result.error("UNAVAILABLE", "Permission not granted.", null)
                }
            } else if (call.method == "setInterruptionFilterAll") {
                if (notificationManager.isNotificationPolicyAccessGranted) {
                    notificationManager.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_ALL)
                    result.success(true)
                } else {
                    result.error("UNAVAILABLE", "Permission not granted.", null)
                }
            } else {
                result.notImplemented()
            }
        }
    }
}
