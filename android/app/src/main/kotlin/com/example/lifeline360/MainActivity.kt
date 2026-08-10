package com.example.lifeline360

import android.annotation.SuppressLint
import android.os.Build
import android.telephony.SmsManager
import android.telephony.SubscriptionManager
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.lifeline360/sms"
    private val TAG = "LifeLine360SMS"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "sendDirectSms" -> {
                    val phone = call.argument<String>("phone")
                    val message = call.argument<String>("message")
                    if (phone.isNullOrBlank() || message.isNullOrBlank()) {
                        result.error("INVALID_ARGS", "Phone or message is null/empty", null)
                        return@setMethodCallHandler
                    }
                    try {
                        val smsManager = getSmsManager()
                        if (smsManager == null) {
                            Log.e(TAG, "SmsManager is null — cannot send SMS")
                            result.error("SMS_UNAVAILABLE", "SmsManager unavailable on this device", null)
                            return@setMethodCallHandler
                        }
                        val parts = smsManager.divideMessage(message)
                        Log.d(TAG, "Sending SMS to $phone in ${parts.size} part(s)")
                        if (parts.size > 1) {
                            smsManager.sendMultipartTextMessage(phone, null, parts, null, null)
                        } else {
                            smsManager.sendTextMessage(phone, null, message, null, null)
                        }
                        Log.d(TAG, "SMS dispatched successfully to $phone")
                        result.success(true)
                    } catch (e: Exception) {
                        Log.e(TAG, "SMS send failed: ${e.message}", e)
                        result.error("SMS_FAILED", e.localizedMessage ?: "Unknown SMS error", null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    /**
     * Returns the best available [SmsManager] for the current device / Android version.
     * Tries a chain of increasingly broad fallbacks so we never return null when a SIM is present.
     */
    @SuppressLint("MissingPermission")
    @Suppress("DEPRECATION")
    private fun getSmsManager(): SmsManager? {
        // Android 12+ (API 31+)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            try {
                // Preferred: use the default SMS subscription slot
                val subId = SubscriptionManager.getDefaultSmsSubscriptionId()
                if (subId != SubscriptionManager.INVALID_SUBSCRIPTION_ID) {
                    val mgr = applicationContext.getSystemService(SmsManager::class.java)
                    if (mgr != null) {
                        return mgr.createForSubscriptionId(subId)
                    }
                }
            } catch (e: Exception) {
                Log.w(TAG, "Android 12+ subscription SmsManager failed, trying getDefault: ${e.message}")
            }
        }
        // Android 6-11 (API 23-30)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            try {
                val mgr = applicationContext.getSystemService(SmsManager::class.java)
                if (mgr != null) return mgr
            } catch (e: Exception) {
                Log.w(TAG, "getSystemService SmsManager failed: ${e.message}")
            }
        }
        // Fallback for all versions
        return try {
            SmsManager.getDefault()
        } catch (e: Exception) {
            Log.e(TAG, "SmsManager.getDefault() also failed: ${e.message}")
            null
        }
    }
}
