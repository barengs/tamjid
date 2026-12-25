package id.or.tamjid.mobile

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat

class AdzanAlarmReceiver : BroadcastReceiver() {
    companion object {
        const val CHANNEL_ID = "adzan_prayer_channel_v1"
        const val CHANNEL_NAME = "Notifikasi Adzan Sholat"
        const val EXTRA_ALARM_ID = "alarm_id"
        const val EXTRA_PRAYER_NAME = "prayer_name"
        const val EXTRA_TIME_TEXT = "time_text"
        const val EXTRA_LOCATION_NAME = "location_name"
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == AdzanScheduler.ACTION_STICKY_REFRESH) {
            AdzanScheduler.refreshStickyNotification(context)
            return
        }

        val alarmId = intent.getIntExtra(EXTRA_ALARM_ID, 2001)
        val prayerName = intent.getStringExtra(EXTRA_PRAYER_NAME) ?: "Sholat"
        val timeText = intent.getStringExtra(EXTRA_TIME_TEXT) ?: ""
        val locationName = intent.getStringExtra(EXTRA_LOCATION_NAME) ?: ""

        val serviceIntent = Intent(context, AdzanPlaybackService::class.java).apply {
            action = AdzanPlaybackService.ACTION_PLAY_ADZAN
            putExtra(AdzanPlaybackService.EXTRA_PRAYER_NAME, prayerName)
            putExtra(AdzanPlaybackService.EXTRA_TIME_TEXT, timeText)
            putExtra(AdzanPlaybackService.EXTRA_LOCATION_NAME, locationName)
        }

        var startedService = false
        try {
            ContextCompat.startForegroundService(context, serviceIntent)
            startedService = true
        } catch (_: Exception) {
            startedService = false
        }

        if (!startedService) {
            postFallbackNotification(context, alarmId, prayerName, timeText, locationName)
        }

        // Jadwalkan ulang alarm berikutnya & perbarui sticky bar otomatis
        AdzanScheduler.rescheduleAll(context)
    }

    private fun postFallbackNotification(
        context: Context,
        alarmId: Int,
        prayerName: String,
        timeText: String,
        locationName: String
    ) {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            ?: return

        val soundUri = Uri.parse("android.resource://${context.packageName}/${R.raw.adzan}")

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            if (nm.getNotificationChannel(CHANNEL_ID) == null) {
                val audioAttributes = AudioAttributes.Builder()
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                    .build()

                val channel = NotificationChannel(
                    CHANNEL_ID,
                    CHANNEL_NAME,
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Pengingat waktu sholat dengan audio adzan E-Panyeppen"
                    setSound(soundUri, audioAttributes)
                    enableVibration(true)
                }
                nm.createNotificationChannel(channel)
            }
        }

        val launchIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pendingFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        val contentIntent = PendingIntent.getActivity(context, alarmId, launchIntent, pendingFlags)

        val bodyText = buildString {
            append("Telah masuk waktu ")
            append(prayerName)
            if (timeText.isNotBlank()) {
                append(" (")
                append(timeText)
                append(")")
            }
            if (locationName.isNotBlank()) {
                append(" — ")
                append(locationName)
            }
        }

        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_adzan)
            .setContentTitle("Waktu Sholat $prayerName")
            .setContentText(bodyText)
            .setStyle(NotificationCompat.BigTextStyle().bigText(bodyText))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setAutoCancel(true)
            .setSound(soundUri)
            .setContentIntent(contentIntent)
            .build()

        nm.notify(alarmId, notification)
    }
}
