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
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.media.MediaRecorder
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import java.io.BufferedWriter
import java.io.File
import java.io.FileWriter
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

/**
 * Records evidence while an SOS is active (US 2.6): the microphone, and the
 * phone's position every few seconds. Everything goes into this app's private
 * folder `files/sos/<session>/` as `audio.m4a` and `gps.csv`, so only this app
 * can open it. A foreground service, so it keeps going when the user leaves
 * the app (for example to call the police).
 */
class SosRecordingService : Service(), LocationListener {
    private var recorder: MediaRecorder? = null
    private var locationManager: LocationManager? = null
    private var gpsWriter: BufferedWriter? = null
    private val handler = Handler(Looper.getMainLooper())
    private val stopAfterLimit = Runnable { stopSelf() }
    private val timeFormat = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss'Z'", Locale.US).apply {
        timeZone = TimeZone.getTimeZone("UTC")
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val session = intent?.getStringExtra(EXTRA_SESSION)
        if (session == null) {
            stopSelf()
            return START_NOT_STICKY
        }
        val intervalMs = intent.getLongExtra(EXTRA_INTERVAL_MS, 3000L)
        startAsForeground()
        stopRecording() // start cleanly if one was already running

        val dir = File(filesDir, "sos/$session").apply { mkdirs() }
        startAudio(File(dir, "audio.m4a"))
        startGps(File(dir, "gps.csv"), intervalMs)
        handler.postDelayed(stopAfterLimit, MAX_DURATION_MS)
        return START_NOT_STICKY // an SOS recording is never restarted by itself
    }

    override fun onDestroy() {
        handler.removeCallbacks(stopAfterLimit)
        stopRecording()
        super.onDestroy()
    }

    private fun startAsForeground() {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= 26) {
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL_ID, "SOS recording", NotificationManager.IMPORTANCE_LOW)
            )
        }
        val notification: Notification = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(applicationInfo.icon)
            .setContentTitle("Sajil Yatra")
            .setContentText("SOS: recording audio and location")
            .setOngoing(true)
            .build()
        val hasLocation = ContextCompat.checkSelfPermission(
            this, Manifest.permission.ACCESS_FINE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
        if (Build.VERSION.SDK_INT >= 30) {
            var type = ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE
            if (hasLocation) type = type or ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION
            startForeground(NOTIFICATION_ID, notification, type)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun startAudio(file: File) {
        try {
            val r = if (Build.VERSION.SDK_INT >= 31) MediaRecorder(this) else {
                @Suppress("DEPRECATION")
                MediaRecorder()
            }
            r.setAudioSource(MediaRecorder.AudioSource.MIC)
            r.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            r.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            r.setAudioEncodingBitRate(64000)
            r.setAudioSamplingRate(22050)
            r.setOutputFile(file.absolutePath)
            r.prepare()
            r.start()
            recorder = r
        } catch (e: Exception) {
            recorder = null // no microphone: the GPS log still runs
        }
    }

    private fun startGps(file: File, intervalMs: Long) {
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.ACCESS_FINE_LOCATION) !=
            PackageManager.PERMISSION_GRANTED
        ) return
        try {
            val writer = BufferedWriter(FileWriter(file, true))
            writer.write("time,latitude,longitude,accuracy_m,speed_ms\n")
            writer.flush()
            gpsWriter = writer
            val lm = getSystemService(Context.LOCATION_SERVICE) as LocationManager
            locationManager = lm
            for (provider in listOf(LocationManager.GPS_PROVIDER, LocationManager.NETWORK_PROVIDER)) {
                if (lm.isProviderEnabled(provider)) {
                    lm.requestLocationUpdates(provider, intervalMs, 0f, this, Looper.getMainLooper())
                }
            }
        } catch (e: Exception) {
            // Location is not available: the audio still records.
        }
    }

    override fun onLocationChanged(location: Location) {
        try {
            gpsWriter?.apply {
                write(
                    "${timeFormat.format(Date())},${location.latitude},${location.longitude}," +
                        "${location.accuracy},${location.speed}\n"
                )
                flush()
            }
        } catch (e: Exception) {
        }
    }

    private fun stopRecording() {
        try {
            locationManager?.removeUpdates(this)
        } catch (e: Exception) {
        }
        locationManager = null
        try {
            gpsWriter?.close()
        } catch (e: Exception) {
        }
        gpsWriter = null
        try {
            recorder?.stop()
        } catch (e: Exception) {
            // Stopped straight away, before any sound: nothing to save.
        }
        try {
            recorder?.release()
        } catch (e: Exception) {
        }
        recorder = null
    }

    companion object {
        const val EXTRA_SESSION = "session"
        const val EXTRA_INTERVAL_MS = "intervalMs"
        private const val CHANNEL_ID = "sos_recording"
        private const val NOTIFICATION_ID = 4712
        private const val MAX_DURATION_MS = 30 * 60 * 1000L // stop after 30 minutes
    }
}
