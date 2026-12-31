package com.valtooy.hiw.voice

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat
import com.valtooy.hiw.R

/**
 * User-triggered microphone foreground service (PRD §3 W1).
 *
 * - Never runs permanently or idle.
 * - Shows a clear notification with Stop & Cancel controls while active.
 * - Stops itself immediately when the recording finishes, cancels, or errors.
 */
class VoiceForegroundService : Service() {
    companion object {
        const val CHANNEL_ID = "hiw_voice_recording"
        const val NOTIFICATION_ID = 4109
        const val ACTION_START = "START"
        const val ACTION_STOP = "STOP"
        const val ACTION_CANCEL = "CANCEL"

        fun start(context: Context) {
            val intent = Intent(context, VoiceForegroundService::class.java).apply {
                action = ACTION_START
            }
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(intent)
                } else {
                    context.startService(intent)
                }
            } catch (_: Throwable) {
                // On restricted launchers/OS states, VoiceCaptureActivity continues visibly.
            }
        }

        fun stop(context: Context) {
            try {
                context.stopService(Intent(context, VoiceForegroundService::class.java))
            } catch (_: Throwable) {
            }
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                OfflineSpeechEngine.stop()
                stopSelfClean()
                return START_NOT_STICKY
            }
            ACTION_CANCEL -> {
                OfflineSpeechEngine.cancel()
                stopSelfClean()
                return START_NOT_STICKY
            }
            else -> {
                ensureChannel()
                val notification = buildNotification()
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                        startForeground(
                            NOTIFICATION_ID,
                            notification,
                            ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE
                        )
                    } else {
                        startForeground(NOTIFICATION_ID, notification)
                    }
                } catch (_: Throwable) {
                    stopSelfClean()
                }
            }
        }
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                stopForeground(STOP_FOREGROUND_REMOVE)
            } else {
                @Suppress("DEPRECATION")
                stopForeground(true)
            }
        } catch (_: Throwable) {
        }
        super.onDestroy()
    }

    private fun stopSelfClean() {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                stopForeground(STOP_FOREGROUND_REMOVE)
            } else {
                @Suppress("DEPRECATION")
                stopForeground(true)
            }
        } catch (_: Throwable) {
        }
        stopSelf()
    }

    private fun ensureChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        val existing = nm.getNotificationChannel(CHANNEL_ID)
        if (existing != null) return
        val channel = NotificationChannel(
            CHANNEL_ID,
            getString(R.string.hiw_voice_channel_name),
            NotificationManager.IMPORTANCE_LOW
        ).apply {
            setSound(null, null)
            enableVibration(false)
            setShowBadge(false)
        }
        nm.createNotificationChannel(channel)
    }

    private fun buildNotification(): Notification {
        val imm = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }

        val stopIntent = PendingIntent.getService(
            this,
            1,
            Intent(this, VoiceForegroundService::class.java).apply { action = ACTION_STOP },
            imm
        )
        val cancelIntent = PendingIntent.getService(
            this,
            2,
            Intent(this, VoiceForegroundService::class.java).apply { action = ACTION_CANCEL },
            imm
        )
        val openIntent = PendingIntent.getActivity(
            this,
            3,
            Intent(this, VoiceCaptureActivity::class.java),
            imm
        )

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_hiw)
            .setContentTitle(getString(R.string.hiw_voice_notif_title))
            .setContentText("Tap Stop when finished speaking")
            .setOngoing(true)
            .setSilent(true)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setContentIntent(openIntent)
            .addAction(0, "Stop", stopIntent)
            .addAction(0, "Cancel", cancelIntent)
            .build()
    }
}
