package id.or.tamjid.mobile

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat

class AdzanPlaybackService : Service() {
    companion object {
        const val ACTION_PLAY_ADZAN = "id.or.tamjid.mobile.ACTION_PLAY_ADZAN"
        const val ACTION_STOP_ADZAN = "id.or.tamjid.mobile.ACTION_STOP_ADZAN"

        const val CHANNEL_ALERT_ID = "adzan_alert_channel_v2"
        const val CHANNEL_ALERT_NAME = "Adzan Waktu Sholat"
        const val NOTIFICATION_ID_PLAYING = 3002
        const val NOTIFICATION_ID_SUMMARY = 3003

        const val EXTRA_PRAYER_NAME = "prayer_name"
        const val EXTRA_TIME_TEXT = "time_text"
        const val EXTRA_LOCATION_NAME = "location_name"
    }

    private var mediaPlayer: MediaPlayer? = null
    private var lastPrayerName: String = "Sholat"
    private var lastTimeText: String = ""
    private var lastLocationName: String = ""

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP_ADZAN -> {
                stopPlaybackAndSelf()
                return START_NOT_STICKY
            }
            ACTION_PLAY_ADZAN, null -> {
                lastPrayerName = intent?.getStringExtra(EXTRA_PRAYER_NAME) ?: "Sholat"
                lastTimeText = intent?.getStringExtra(EXTRA_TIME_TEXT) ?: ""
                lastLocationName = intent?.getStringExtra(EXTRA_LOCATION_NAME) ?: ""

                ensureAlertChannel()
                val notification = buildPlayingNotification(
                    prayerName = lastPrayerName,
                    timeText = lastTimeText,
                    locationName = lastLocationName
                )
                startForegroundCompat(NOTIFICATION_ID_PLAYING, notification)
                playAdzanAudio()
                return START_NOT_STICKY
            }
            else -> return START_NOT_STICKY
        }
    }

    private fun startForegroundCompat(id: Int, notification: Notification) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(id, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
        } else {
            startForeground(id, notification)
        }
    }

    private fun ensureAlertChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
            if (nm.getNotificationChannel(CHANNEL_ALERT_ID) == null) {
                val channel = NotificationChannel(
                    CHANNEL_ALERT_ID,
                    CHANNEL_ALERT_NAME,
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Notifikasi saat masuk waktu sholat dengan pemutaran audio adzan penuh"
                    // Audio diputar oleh MediaPlayer dengan USAGE_ALARM agar tidak terpotong & tidak ganda
                    setSound(null, null)
                    enableVibration(true)
                }
                nm.createNotificationChannel(channel)
            }
        }
    }

    private fun pendingIntentFlags(): Int {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
    }

    private fun buildPlayingNotification(
        prayerName: String,
        timeText: String,
        locationName: String
    ): Notification {
        val launchIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val contentPi = PendingIntent.getActivity(
            this,
            NOTIFICATION_ID_PLAYING,
            launchIntent,
            pendingIntentFlags()
        )

        val stopIntent = Intent(this, AdzanPlaybackService::class.java).apply {
            action = ACTION_STOP_ADZAN
        }
        val stopPi = PendingIntent.getService(
            this,
            NOTIFICATION_ID_PLAYING + 10,
            stopIntent,
            pendingIntentFlags()
        )

        val title = if (timeText.isNotBlank()) {
            "Waktu Sholat $prayerName ($timeText)"
        } else {
            "Waktu Sholat $prayerName"
        }
        val body = buildString {
            append("Telah masuk waktu ")
            append(prayerName)
            if (locationName.isNotBlank()) {
                append(" — ")
                append(locationName)
            }
        }

        return NotificationCompat.Builder(this, CHANNEL_ALERT_ID)
            .setSmallIcon(R.drawable.ic_stat_adzan)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setContentIntent(contentPi)
            .setDeleteIntent(stopPi)
            .addAction(0, "Hentikan Adzan", stopPi)
            .build()
    }

    private fun postSummaryNotification() {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        val launchIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val contentPi = PendingIntent.getActivity(
            this,
            NOTIFICATION_ID_SUMMARY,
            launchIntent,
            pendingIntentFlags()
        )

        val title = if (lastTimeText.isNotBlank()) {
            "Waktu Sholat $lastPrayerName ($lastTimeText)"
        } else {
            "Waktu Sholat $lastPrayerName"
        }
        val body = buildString {
            append("Telah masuk waktu ")
            append(lastPrayerName)
            if (lastLocationName.isNotBlank()) {
                append(" — ")
                append(lastLocationName)
            }
        }

        val summary = NotificationCompat.Builder(this, CHANNEL_ALERT_ID)
            .setSmallIcon(R.drawable.ic_stat_adzan)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setAutoCancel(true)
            .setContentIntent(contentPi)
            .build()

        nm.notify(NOTIFICATION_ID_SUMMARY, summary)
    }

    private fun playAdzanAudio() {
        releaseMediaPlayer()
        try {
            val afd = resources.openRawResourceFd(R.raw.adzan) ?: run {
                stopPlaybackAndSelf()
                return
            }
            val player = MediaPlayer()
            mediaPlayer = player
            player.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                    .build()
            )
            afd.use {
                player.setDataSource(it.fileDescriptor, it.startOffset, it.length)
            }
            player.setOnCompletionListener {
                postSummaryNotification()
                AdzanScheduler.refreshStickyNotification(applicationContext)
                stopPlaybackAndSelf()
            }
            player.setOnErrorListener { _, _, _ ->
                stopPlaybackAndSelf()
                true
            }
            player.prepare()
            player.start()
        } catch (_: Exception) {
            stopPlaybackAndSelf()
        }
    }

    private fun releaseMediaPlayer() {
        val player = mediaPlayer
        mediaPlayer = null
        if (player != null) {
            try {
                if (player.isPlaying) {
                    player.stop()
                }
            } catch (_: Exception) {
            }
            try {
                player.release()
            } catch (_: Exception) {
            }
        }
    }

    private fun stopPlaybackAndSelf() {
        releaseMediaPlayer()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
        stopSelf()
    }

    override fun onDestroy() {
        releaseMediaPlayer()
        super.onDestroy()
    }
}
