package com.masrouf.tracker.masrouf_tracker

import android.Manifest
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Telephony
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.masrouf.tracker/sms"
    private val smsPermissionRequestCode = 4021

    private var methodChannel: MethodChannel? = null
    private var pendingPermissionResult: MethodChannel.Result? = null
    private var pendingSharedSms: String? = null
    private var smsReceiver: BroadcastReceiver? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        captureIntentSms(intent)

        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
        methodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "hasSmsPermission" -> result.success(hasSmsPermissions())
                "requestSmsPermission" -> requestSmsPermissions(result)
                "readRecentSms" -> {
                    val days = call.argument<Int>("days") ?: 30
                    if (!hasSmsPermissions()) {
                        result.error("NO_PERMISSION", "SMS permission not granted", null)
                    } else {
                        result.success(readInboxMessages(days))
                    }
                }
                "getInitialSharedSms" -> {
                    val sms = pendingSharedSms
                    pendingSharedSms = null
                    result.success(sms)
                }
                else -> result.notImplemented()
            }
        }

        registerSmsReceiver()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val sms = extractDeepLinkSms(intent)
        if (!sms.isNullOrBlank()) {
            methodChannel?.invokeMethod(
                "onIncomingSms",
                mapOf(
                    "sender" to "DeepLink",
                    "body" to sms,
                    "date" to System.currentTimeMillis()
                )
            )
        }
    }

    override fun onDestroy() {
        smsReceiver?.let {
            try {
                unregisterReceiver(it)
            } catch (_: IllegalArgumentException) {
            }
        }
        smsReceiver = null
        super.onDestroy()
    }

    private fun hasSmsPermissions(): Boolean {
        val readGranted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.READ_SMS
        ) == PackageManager.PERMISSION_GRANTED
        val receiveGranted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.RECEIVE_SMS
        ) == PackageManager.PERMISSION_GRANTED
        return readGranted && receiveGranted
    }

    private fun requestSmsPermissions(result: MethodChannel.Result) {
        if (hasSmsPermissions()) {
            result.success(true)
            return
        }
        pendingPermissionResult = result
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.READ_SMS, Manifest.permission.RECEIVE_SMS),
            smsPermissionRequestCode
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == smsPermissionRequestCode) {
            val granted = grantResults.isNotEmpty() &&
                grantResults.all { it == PackageManager.PERMISSION_GRANTED }
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
            if (granted) registerSmsReceiver()
        }
    }

    private fun registerSmsReceiver() {
        if (smsReceiver != null || !hasSmsPermissions()) return
        smsReceiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                if (intent?.action != Telephony.Sms.Intents.SMS_RECEIVED_ACTION) return
                val messages = Telephony.Sms.Intents.getMessagesFromIntent(intent)
                if (messages.isNullOrEmpty()) return
                val sender = messages.first().displayOriginatingAddress ?: ""
                val body = messages.joinToString(separator = "") { it.messageBody ?: "" }
                val date = messages.first().timestampMillis
                methodChannel?.invokeMethod(
                    "onIncomingSms",
                    mapOf("sender" to sender, "body" to body, "date" to date)
                )
            }
        }
        val filter = IntentFilter(Telephony.Sms.Intents.SMS_RECEIVED_ACTION)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(smsReceiver, filter, Context.RECEIVER_EXPORTED)
        } else {
            registerReceiver(smsReceiver, filter)
        }
    }

    private fun readInboxMessages(days: Int): List<Map<String, Any>> {
        val list = mutableListOf<Map<String, Any>>()
        val cutoffMillis = System.currentTimeMillis() - (days.toLong() * 24L * 60L * 60L * 1000L)
        val uri = Uri.parse("content://sms/inbox")
        val projection = arrayOf("address", "body", "date")
        val selection = "date >= ?"
        val selectionArgs = arrayOf(cutoffMillis.toString())
        val sortOrder = "date DESC"

        contentResolver.query(uri, projection, selection, selectionArgs, sortOrder)?.use { cursor ->
            val addrIdx = cursor.getColumnIndex("address")
            val bodyIdx = cursor.getColumnIndex("body")
            val dateIdx = cursor.getColumnIndex("date")
            while (cursor.moveToNext() && list.size < 300) {
                val sender = if (addrIdx >= 0) cursor.getString(addrIdx) ?: "" else ""
                val body = if (bodyIdx >= 0) cursor.getString(bodyIdx) ?: "" else ""
                val date = if (dateIdx >= 0) cursor.getLong(dateIdx) else System.currentTimeMillis()
                list.add(mapOf("sender" to sender, "body" to body, "date" to date))
            }
        }
        return list
    }

    private fun captureIntentSms(intent: Intent?) {
        val sms = extractDeepLinkSms(intent)
        if (!sms.isNullOrBlank()) {
            pendingSharedSms = sms
        }
    }

    private fun extractDeepLinkSms(intent: Intent?): String? {
        val data = intent?.data ?: return null
        if (data.scheme == "masrouf" && data.host == "add") {
            return data.getQueryParameter("sms")
        }
        return null
    }
}
