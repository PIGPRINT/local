package com.example.sajilyatra.sajilyatra

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import android.telephony.SmsManager
import android.view.KeyEvent
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// local_auth (fingerprint / Face ID) needs a FragmentActivity.
// The panic alert also needs two things Dart cannot do alone: hear the volume
// buttons while the app is open, and send an SMS without opening any screen.
class MainActivity : FlutterFragmentActivity() {
    private var channel: MethodChannel? = null
    private var pendingPermission: MethodChannel.Result? = null
    private var pendingAudioPermission: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sajilyatra/alarm")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "start" -> { AlarmPlayer.start(this); result.success(null) }
                    "stop" -> { AlarmPlayer.stop(); result.success(null) }
                    else -> result.notImplemented()
                }
            }
        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sajilyatra/panic")
        channel = ch
        ch.setMethodCallHandler { call, result ->
            when (call.method) {
                "hasSmsPermission" -> result.success(hasSmsPermission())
                "requestSmsPermission" -> {
                    if (hasSmsPermission()) {
                        result.success(true)
                    } else {
                        pendingPermission = result
                        ActivityCompat.requestPermissions(
                            this, arrayOf(Manifest.permission.SEND_SMS), SMS_REQUEST
                        )
                    }
                }
                "sendSms" -> result.success(sendSms(call.argument("numbers"), call.argument("body")))
                "configurePanic" -> result.success(configurePanic(call.argument("json")))
                "requestAudioPermission" -> {
                    if (hasAudioPermission()) {
                        result.success(true)
                    } else {
                        pendingAudioPermission = result
                        ActivityCompat.requestPermissions(
                            this, arrayOf(Manifest.permission.RECORD_AUDIO), AUDIO_REQUEST
                        )
                    }
                }
                "startSosRecording" ->
                    result.success(startSosRecording(call.argument("session"), call.argument("intervalMs")))
                "stopSosRecording" -> result.success(stopSosRecording())
                else -> result.notImplemented()
            }
        }
    }

    /**
     * Saves the panic settings for the background service and starts it (or
     * stops it when no trigger is on). True means the service now handles the
     * triggers, so the app itself should not.
     */
    private fun configurePanic(json: String?): Boolean {
        if (json == null) return false
        return try {
            getSharedPreferences(PanicWatchService.CONFIG_PREFS, MODE_PRIVATE)
                .edit().putString(PanicWatchService.CONFIG_KEY, json).apply()
            val config = org.json.JSONObject(json)
            val intent = android.content.Intent(this, PanicWatchService::class.java)
            if (config.optBoolean("shake") || config.optBoolean("volume")) {
                ContextCompat.startForegroundService(this, intent)
            } else {
                stopService(intent)
            }
            true
        } catch (e: Exception) {
            false
        }
    }

    private fun hasAudioPermission() =
        ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO) ==
            PackageManager.PERMISSION_GRANTED

    /** Starts recording audio and GPS for an SOS (see SosRecordingService). */
    private fun startSosRecording(session: String?, intervalMs: Number?): Boolean {
        if (session == null || !hasAudioPermission()) return false
        return try {
            val intent = android.content.Intent(this, SosRecordingService::class.java)
                .putExtra(SosRecordingService.EXTRA_SESSION, session)
                .putExtra(SosRecordingService.EXTRA_INTERVAL_MS, (intervalMs ?: 3000).toLong())
            ContextCompat.startForegroundService(this, intent)
            true
        } catch (e: Exception) {
            false
        }
    }

    private fun stopSosRecording(): Boolean =
        try {
            stopService(android.content.Intent(this, SosRecordingService::class.java))
            true
        } catch (e: Exception) {
            false
        }

    private fun hasSmsPermission() =
        ContextCompat.checkSelfPermission(this, Manifest.permission.SEND_SMS) ==
            PackageManager.PERMISSION_GRANTED

    private fun sendSms(numbers: List<String>?, body: String?): Boolean {
        if (numbers == null || body == null || !hasSmsPermission()) return false
        return try {
            @Suppress("DEPRECATION")
            val sms = if (Build.VERSION.SDK_INT >= 31) {
                getSystemService(SmsManager::class.java)
            } else {
                SmsManager.getDefault()
            }
            val parts = sms.divideMessage(body)
            for (number in numbers) {
                sms.sendMultipartTextMessage(number, null, parts, null, null)
            }
            true
        } catch (e: Exception) {
            false
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == AUDIO_REQUEST) {
            pendingAudioPermission?.success(
                grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            )
            pendingAudioPermission = null
        }
        if (requestCode == SMS_REQUEST) {
            pendingPermission?.success(
                grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            )
            pendingPermission = null
        }
    }

    // Tell Dart about each volume-button press (the volume still changes as usual).
    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        if ((keyCode == KeyEvent.KEYCODE_VOLUME_UP || keyCode == KeyEvent.KEYCODE_VOLUME_DOWN) &&
            event?.repeatCount == 0
        ) {
            channel?.invokeMethod("volumeKey", null)
        }
        return super.onKeyDown(keyCode, event)
    }

    companion object {
        private const val SMS_REQUEST = 1001
        private const val AUDIO_REQUEST = 1002
    }
}
