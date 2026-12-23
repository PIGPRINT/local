package com.example.sajilyatra.sajilyatra

import android.content.Context
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator

/** Rings and vibrates like an alarm clock, for "wake me before my stop". */
object AlarmPlayer {
    private const val MAX_MS = 60_000L
    private val handler = Handler(Looper.getMainLooper())
    private var player: MediaPlayer? = null
    private var vibrator: Vibrator? = null

    fun start(context: Context) {
        val app = context.applicationContext
        stop()
        handler.postDelayed({ stop() }, MAX_MS)

        @Suppress("DEPRECATION")
        val v = app.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        vibrator = v
        try {
            // An alarm may vibrate while the app is in the background.
            val pattern = longArrayOf(0, 700, 400)
            @Suppress("DEPRECATION")
            if (Build.VERSION.SDK_INT >= 26) {
                v?.vibrate(VibrationEffect.createWaveform(pattern, 0), attributes())
            } else {
                v?.vibrate(pattern, 0, attributes())
            }
        } catch (e: Exception) {
        }

        val sound = RingtoneManager.getActualDefaultRingtoneUri(app, RingtoneManager.TYPE_ALARM)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
        val p = MediaPlayer()
        try {
            p.setAudioAttributes(attributes())
            p.setDataSource(app, sound)
            p.isLooping = true
            p.setWakeMode(app, PowerManager.PARTIAL_WAKE_LOCK)
            p.prepare()
            p.start()
            player = p
        } catch (e: Exception) {
            p.release() // no sound on this phone: the vibration goes on
        }
    }

    fun stop() {
        handler.removeCallbacksAndMessages(null)
        try {
            vibrator?.cancel()
        } catch (e: Exception) {
        }
        vibrator = null
        player?.release()
        player = null
    }

    private fun attributes() = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_ALARM)
        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
        .build()
}
