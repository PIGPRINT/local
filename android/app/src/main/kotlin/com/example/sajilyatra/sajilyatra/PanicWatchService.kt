package com.example.sajilyatra.sajilyatra

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.location.Location
import android.location.LocationManager
import android.media.VolumeProvider
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.os.SystemClock
import android.os.VibrationEffect
import android.os.Vibrator
import android.telephony.SmsManager
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import org.json.JSONObject
import kotlin.math.abs
import kotlin.math.sqrt

/**
 * Keeps the panic alert (US 2.2) working while the app is in the background:
 * a foreground service that listens for a hard shake and for two volume
 * presses, then texts the saved contacts without opening any screen.
 *
 * It works on its own (no Flutter needed), so everything it needs is saved by
 * the app in [CONFIG_PREFS] each time the settings, contacts or language change.
 */
class PanicWatchService : Service(), SensorEventListener {
    private var sensorManager: SensorManager? = null
    private var wakeLock: PowerManager.WakeLock? = null
    private var session: MediaSession? = null
    private var gravityFallback = false // true when only the plain accelerometer exists

    private val shakeHits = ArrayDeque<Long>()
    private var lastVolumePressAt = 0L
    private var lastAlertAt = 0L

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val config = loadConfig(this)
        if (config == null || (!config.optBoolean("shake") && !config.optBoolean("volume"))) {
            stopWatching()
            stopSelf()
            return START_NOT_STICKY
        }
        startAsForeground()
        stopWatching() // re-start cleanly with the new settings
        if (config.optBoolean("shake")) watchShake()
        if (config.optBoolean("volume")) watchVolume()
        return START_STICKY
    }

    override fun onDestroy() {
        stopWatching()
        super.onDestroy()
    }

    // ---- notification (Android requires one for a foreground service) ----

    private fun startAsForeground() {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= 26) {
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL_ID, "Panic alert", NotificationManager.IMPORTANCE_MIN)
            )
        }
        val notification: Notification = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(applicationInfo.icon)
            .setContentTitle("Sajil Yatra")
            .setContentText("Panic alert is on")
            .setOngoing(true)
            .setPriority(NotificationCompat.PRIORITY_MIN)
            .build()

        val hasLocation = ContextCompat.checkSelfPermission(
            this, Manifest.permission.ACCESS_FINE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
        when {
            Build.VERSION.SDK_INT >= 34 -> {
                // specialUse keeps the sensors alive; location lets us read the position.
                var type = ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
                if (hasLocation) type = type or ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION
                startForeground(NOTIFICATION_ID, notification, type)
            }
            Build.VERSION.SDK_INT >= 29 && hasLocation ->
                startForeground(
                    NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION
                )
            else -> startForeground(NOTIFICATION_ID, notification)
        }
    }

    // ---- shake ----

    private fun watchShake() {
        val sm = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        sensorManager = sm
        var sensor = sm.getDefaultSensor(Sensor.TYPE_LINEAR_ACCELERATION)
        gravityFallback = false
        if (sensor == null) {
            sensor = sm.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
            gravityFallback = true
        }
        if (sensor == null) return
        // Keep the CPU awake so readings keep coming with the screen off.
        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "sajilyatra:panic").apply {
            setReferenceCounted(false)
            acquire()
        }
        sm.registerListener(this, sensor, SensorManager.SENSOR_DELAY_GAME)
    }

    override fun onSensorChanged(event: SensorEvent) {
        val x = event.values[0]
        val y = event.values[1]
        val z = event.values[2]
        var magnitude = sqrt(x * x + y * y + z * z)
        if (gravityFallback) magnitude = abs(magnitude - SensorManager.GRAVITY_EARTH)
        if (magnitude < SHAKE_THRESHOLD) return // walking stays well under this

        val now = SystemClock.elapsedRealtime()
        if (shakeHits.isNotEmpty() && now - shakeHits.last() < SHAKE_MIN_GAP_MS) return
        shakeHits.addLast(now)
        while (shakeHits.isNotEmpty() && now - shakeHits.first() > SHAKE_WINDOW_MS) {
            shakeHits.removeFirst()
        }
        if (shakeHits.size >= SHAKES_NEEDED) {
            shakeHits.clear()
            alert()
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}

    // ---- volume buttons ----

    // An active "playing" media session gets the volume buttons even with the
    // screen off. Side effect: while this is on, the buttons no longer change
    // the volume (the app tells the user).
    private fun watchVolume() {
        val s = MediaSession(this, "SajilYatraPanic")
        s.setPlaybackState(
            PlaybackState.Builder()
                .setState(PlaybackState.STATE_PLAYING, 0, 1f)
                .setActions(0)
                .build()
        )
        s.setPlaybackToRemote(object : VolumeProvider(VOLUME_CONTROL_RELATIVE, 100, 50) {
            override fun onAdjustVolume(direction: Int) {
                if (direction != 0) onVolumePress()
            }
        })
        s.isActive = true
        session = s
    }

    private fun onVolumePress() {
        val now = SystemClock.elapsedRealtime()
        if (lastVolumePressAt != 0L && now - lastVolumePressAt <= DOUBLE_PRESS_MS) {
            lastVolumePressAt = 0L
            alert()
        } else {
            lastVolumePressAt = now
        }
    }

    private fun stopWatching() {
        sensorManager?.unregisterListener(this)
        sensorManager = null
        session?.release()
        session = null
        wakeLock?.let { if (it.isHeld) it.release() }
        wakeLock = null
        shakeHits.clear()
    }

    // ---- the alert ----

    /** Buzz, find the position and text the contacts. At most once every 30 seconds. */
    private fun alert() {
        val now = SystemClock.elapsedRealtime()
        if (lastAlertAt != 0L && now - lastAlertAt < COOLDOWN_MS) return
        lastAlertAt = now

        buzz()
        val config = loadConfig(this) ?: return
        val numbers = config.optJSONArray("numbers") ?: return
        if (numbers.length() == 0) return
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.SEND_SMS) !=
            PackageManager.PERMISSION_GRANTED
        ) return

        val location = lastKnownLocation()
        val time = formatTime(config.optBoolean("nepali"))
        val body = if (location != null) {
            config.optString("bodyWithLocation")
                .replace("{LINK}", "https://maps.google.com/?q=%.6f,%.6f".format(
                    java.util.Locale.US, location.latitude, location.longitude))
                .replace("{TIME}", time)
        } else {
            config.optString("bodyNoLocation").replace("{TIME}", time)
        }
        try {
            @Suppress("DEPRECATION")
            val sms = if (Build.VERSION.SDK_INT >= 31) {
                getSystemService(SmsManager::class.java)
            } else {
                SmsManager.getDefault()
            }
            val parts = sms.divideMessage(body)
            for (i in 0 until numbers.length()) {
                sms.sendMultipartTextMessage(numbers.getString(i), null, parts, null, null)
            }
        } catch (e: Exception) {
            // Nothing to show: the alert is silent by design.
        }
    }

    private fun buzz() {
        try {
            val v = getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
            if (Build.VERSION.SDK_INT >= 26) {
                v.vibrate(VibrationEffect.createOneShot(300, VibrationEffect.DEFAULT_AMPLITUDE))
            } else {
                @Suppress("DEPRECATION")
                v.vibrate(300)
            }
        } catch (e: Exception) {
        }
    }

    private fun lastKnownLocation(): Location? {
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.ACCESS_FINE_LOCATION) !=
            PackageManager.PERMISSION_GRANTED
        ) return null
        return try {
            val lm = getSystemService(Context.LOCATION_SERVICE) as LocationManager
            listOf(
                LocationManager.GPS_PROVIDER,
                LocationManager.NETWORK_PROVIDER,
                LocationManager.PASSIVE_PROVIDER
            ).mapNotNull { lm.getLastKnownLocation(it) }.maxByOrNull { it.time }
        } catch (e: Exception) {
            null
        }
    }

    private fun formatTime(nepali: Boolean): String {
        val c = java.util.Calendar.getInstance()
        val text = "%02d:%02d".format(
            java.util.Locale.US, c.get(java.util.Calendar.HOUR_OF_DAY), c.get(java.util.Calendar.MINUTE)
        )
        if (!nepali) return text
        val digits = "०१२३४५६७८९"
        return text.map { if (it in '0'..'9') digits[it - '0'] else it }.joinToString("")
    }

    companion object {
        const val CONFIG_PREFS = "panic_config"
        const val CONFIG_KEY = "json"
        private const val CHANNEL_ID = "panic"
        private const val NOTIFICATION_ID = 4711

        // Same numbers as ShakeDetector / DoublePressDetector in panic_detectors.dart.
        private const val SHAKE_THRESHOLD = 15f // m/s^2, gravity removed
        private const val SHAKES_NEEDED = 3
        private const val SHAKE_WINDOW_MS = 1500L
        private const val SHAKE_MIN_GAP_MS = 150L
        private const val DOUBLE_PRESS_MS = 800L
        private const val COOLDOWN_MS = 30_000L

        fun loadConfig(context: Context): JSONObject? {
            val raw = context.getSharedPreferences(CONFIG_PREFS, Context.MODE_PRIVATE)
                .getString(CONFIG_KEY, null) ?: return null
            return try {
                JSONObject(raw)
            } catch (e: Exception) {
                null
            }
        }
    }
}
