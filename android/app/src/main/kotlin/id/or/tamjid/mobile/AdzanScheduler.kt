package id.or.tamjid.mobile

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat
import java.util.Calendar
import java.util.Locale
import java.util.TimeZone
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.acos
import kotlin.math.asin
import kotlin.math.atan
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.roundToInt
import kotlin.math.sin
import kotlin.math.tan

data class NativePrayerTime(
    val key: String,
    val name: String,
    val timeText: String,
    val triggerAtMs: Long
)

data class NativePrayerSchedule(
    val subuh: NativePrayerTime,
    val dzuhur: NativePrayerTime,
    val ashar: NativePrayerTime,
    val maghrib: NativePrayerTime,
    val isya: NativePrayerTime
) {
    val wajibList: List<NativePrayerTime>
        get() = listOf(subuh, dzuhur, ashar, maghrib, isya)
}

object AdzanScheduler {
    private const val PREFS_NAME = "adzan_native_prefs"
    private const val KEY_ADZAN_ENABLED = "adzan_enabled"
    private const val KEY_STICKY_ENABLED = "sticky_enabled"
    private const val KEY_LOC_NAME = "loc_name"
    private const val KEY_LOC_LAT = "loc_lat"
    private const val KEY_LOC_LNG = "loc_lng"
    private const val KEY_LOC_TZ = "loc_tz"
    private const val KEY_PRAYER_PREFIX = "prayer_"

    const val ACTION_PRAYER_ALARM = "id.or.tamjid.mobile.ACTION_PRAYER_ALARM"
    const val ACTION_STICKY_REFRESH = "id.or.tamjid.mobile.ACTION_STICKY_REFRESH"

    const val CHANNEL_STICKY_ID = "adzan_sticky_bar_v1"
    const val CHANNEL_STICKY_NAME = "Jadwal Sholat di Top Bar"
    const val NOTIFICATION_ID_STICKY = 3001

    const val ALARM_ID_START = 2001
    const val ALARM_ID_END = 2015
    const val ALARM_ID_STICKY_REFRESH = 2099

    private val WAJIB_KEYS = listOf("subuh", "dzuhur", "ashar", "maghrib", "isya")

    private const val DEFAULT_LOC_NAME = "Pamekasan (Panyeppen)"
    private const val DEFAULT_LAT = -7.0750
    private const val DEFAULT_LNG = 113.4333
    private const val DEFAULT_TZ = 7.0

    private const val DEG2RAD = PI / 180.0
    private const val RAD2DEG = 180.0 / PI

    fun saveConfig(
        context: Context,
        adzanEnabled: Boolean,
        stickyEnabled: Boolean,
        locationName: String,
        lat: Double,
        lng: Double,
        tzOffset: Double,
        prayerEnabled: Map<String, Boolean>
    ) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val editor = prefs.edit()
            .putBoolean(KEY_ADZAN_ENABLED, adzanEnabled)
            .putBoolean(KEY_STICKY_ENABLED, stickyEnabled)
            .putString(KEY_LOC_NAME, locationName.ifBlank { DEFAULT_LOC_NAME })
            .putLong(KEY_LOC_LAT, java.lang.Double.doubleToRawLongBits(lat))
            .putLong(KEY_LOC_LNG, java.lang.Double.doubleToRawLongBits(lng))
            .putLong(KEY_LOC_TZ, java.lang.Double.doubleToRawLongBits(tzOffset))

        for (key in WAJIB_KEYS) {
            editor.putBoolean("$KEY_PRAYER_PREFIX$key", prayerEnabled[key] ?: true)
        }
        editor.apply()
    }

    private fun readDouble(prefs: android.content.SharedPreferences, key: String, fallback: Double): Double {
        return if (prefs.contains(key)) {
            java.lang.Double.longBitsToDouble(prefs.getLong(key, java.lang.Double.doubleToRawLongBits(fallback)))
        } else {
            fallback
        }
    }

    private fun pendingIntentFlags(): Int {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
    }

    fun cancelPrayerAlarmsOnly(context: Context) {
        val am = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val flags = pendingIntentFlags()
        for (alarmId in ALARM_ID_START..ALARM_ID_END) {
            val intent = Intent(context, AdzanAlarmReceiver::class.java).apply {
                action = ACTION_PRAYER_ALARM
            }
            val pi = PendingIntent.getBroadcast(context, alarmId, intent, flags)
            am.cancel(pi)
        }
    }

    private fun cancelStickyRefreshAlarm(context: Context) {
        val am = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val intent = Intent(context, AdzanAlarmReceiver::class.java).apply {
            action = ACTION_STICKY_REFRESH
        }
        val pi = PendingIntent.getBroadcast(context, ALARM_ID_STICKY_REFRESH, intent, pendingIntentFlags())
        am.cancel(pi)
    }

    fun cancelAll(context: Context) {
        cancelPrayerAlarmsOnly(context)
        cancelStickyRefreshAlarm(context)
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
        nm?.cancel(NOTIFICATION_ID_STICKY)
    }

    private fun scheduleAlarmAt(am: AlarmManager, triggerAtMs: Long, pi: PendingIntent) {
        val canExact = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            am.canScheduleExactAlarms()
        } else {
            true
        }
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                if (canExact) {
                    am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMs, pi)
                } else {
                    am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMs, pi)
                }
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.KITKAT) {
                am.setExact(AlarmManager.RTC_WAKEUP, triggerAtMs, pi)
            } else {
                am.set(AlarmManager.RTC_WAKEUP, triggerAtMs, pi)
            }
        } catch (_: SecurityException) {
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMs, pi)
                } else {
                    am.set(AlarmManager.RTC_WAKEUP, triggerAtMs, pi)
                }
            } catch (_: Exception) {
            }
        }
    }

    fun rescheduleAll(context: Context): Int {
        cancelPrayerAlarmsOnly(context)

        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val adzanEnabled = prefs.getBoolean(KEY_ADZAN_ENABLED, false)
        val locName = prefs.getString(KEY_LOC_NAME, DEFAULT_LOC_NAME) ?: DEFAULT_LOC_NAME
        val lat = readDouble(prefs, KEY_LOC_LAT, DEFAULT_LAT)
        val lng = readDouble(prefs, KEY_LOC_LNG, DEFAULT_LNG)
        val tzOffset = readDouble(prefs, KEY_LOC_TZ, DEFAULT_TZ)

        var scheduled = 0
        if (adzanEnabled) {
            val am = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
            if (am != null) {
                val nowMs = System.currentTimeMillis()
                val tz = timeZoneFromOffset(tzOffset)
                val calToday = Calendar.getInstance(tz).apply { timeInMillis = nowMs }
                val calTomorrow = Calendar.getInstance(tz).apply {
                    timeInMillis = nowMs
                    add(Calendar.DAY_OF_YEAR, 1)
                }

                val candidates = mutableListOf<NativePrayerTime>()
                for (cal in listOf(calToday, calTomorrow)) {
                    val sched = calculateKemenagSchedule(
                        year = cal.get(Calendar.YEAR),
                        month = cal.get(Calendar.MONTH) + 1,
                        day = cal.get(Calendar.DAY_OF_MONTH),
                        lat = lat,
                        lng = lng,
                        tzOffset = tzOffset
                    )
                    for (entry in sched.wajibList) {
                        val enabledForKey = prefs.getBoolean("$KEY_PRAYER_PREFIX${entry.key}", true)
                        if (enabledForKey && entry.triggerAtMs > nowMs) {
                            candidates.add(entry)
                        }
                    }
                }

                candidates.sortBy { it.triggerAtMs }
                val flags = pendingIntentFlags()
                for ((idx, item) in candidates.take(10).withIndex()) {
                    val alarmId = ALARM_ID_START + idx
                    val intent = Intent(context, AdzanAlarmReceiver::class.java).apply {
                        action = ACTION_PRAYER_ALARM
                        putExtra(AdzanAlarmReceiver.EXTRA_ALARM_ID, alarmId)
                        putExtra(AdzanAlarmReceiver.EXTRA_PRAYER_NAME, item.name)
                        putExtra(AdzanAlarmReceiver.EXTRA_TIME_TEXT, item.timeText)
                        putExtra(AdzanAlarmReceiver.EXTRA_LOCATION_NAME, locName)
                    }
                    val pi = PendingIntent.getBroadcast(context, alarmId, intent, flags)
                    scheduleAlarmAt(am, item.triggerAtMs, pi)
                    scheduled++
                }
            }
        }

        refreshStickyNotification(context)
        return scheduled
    }

    fun refreshStickyNotification(context: Context) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val stickyEnabled = prefs.getBoolean(KEY_STICKY_ENABLED, false)
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return

        if (!stickyEnabled) {
            cancelStickyRefreshAlarm(context)
            nm.cancel(NOTIFICATION_ID_STICKY)
            return
        }

        val locName = prefs.getString(KEY_LOC_NAME, DEFAULT_LOC_NAME) ?: DEFAULT_LOC_NAME
        val lat = readDouble(prefs, KEY_LOC_LAT, DEFAULT_LAT)
        val lng = readDouble(prefs, KEY_LOC_LNG, DEFAULT_LNG)
        val tzOffset = readDouble(prefs, KEY_LOC_TZ, DEFAULT_TZ)

        val nowMs = System.currentTimeMillis()
        val tz = timeZoneFromOffset(tzOffset)
        val calToday = Calendar.getInstance(tz).apply { timeInMillis = nowMs }
        val calTomorrow = Calendar.getInstance(tz).apply {
            timeInMillis = nowMs
            add(Calendar.DAY_OF_YEAR, 1)
        }

        val todaySchedule = calculateKemenagSchedule(
            year = calToday.get(Calendar.YEAR),
            month = calToday.get(Calendar.MONTH) + 1,
            day = calToday.get(Calendar.DAY_OF_MONTH),
            lat = lat,
            lng = lng,
            tzOffset = tzOffset
        )
        val tomorrowSchedule = calculateKemenagSchedule(
            year = calTomorrow.get(Calendar.YEAR),
            month = calTomorrow.get(Calendar.MONTH) + 1,
            day = calTomorrow.get(Calendar.DAY_OF_MONTH),
            lat = lat,
            lng = lng,
            tzOffset = tzOffset
        )

        val nextPrayer = todaySchedule.wajibList.firstOrNull { it.triggerAtMs > nowMs }
            ?: tomorrowSchedule.subuh

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            if (nm.getNotificationChannel(CHANNEL_STICKY_ID) == null) {
                val channel = NotificationChannel(
                    CHANNEL_STICKY_ID,
                    CHANNEL_STICKY_NAME,
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = "Menampilkan jadwal sholat berikutnya secara permanen di top bar"
                    setShowBadge(false)
                    enableVibration(false)
                    setSound(null, null)
                }
                nm.createNotificationChannel(channel)
            }
        }

        val launchIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val contentPi = PendingIntent.getActivity(
            context,
            NOTIFICATION_ID_STICKY,
            launchIntent,
            pendingIntentFlags()
        )

        val refreshIntent = Intent(context, AdzanAlarmReceiver::class.java).apply {
            action = ACTION_STICKY_REFRESH
        }
        val refreshPi = PendingIntent.getBroadcast(
            context,
            ALARM_ID_STICKY_REFRESH + 1,
            refreshIntent,
            pendingIntentFlags()
        )

        val summaryLines = "$locName\n" +
            "Subuh ${todaySchedule.subuh.timeText}  •  Dzuhur ${todaySchedule.dzuhur.timeText}  •  Ashar ${todaySchedule.ashar.timeText}\n" +
            "Maghrib ${todaySchedule.maghrib.timeText}  •  Isya ${todaySchedule.isya.timeText}"

        val builder = NotificationCompat.Builder(context, CHANNEL_STICKY_ID)
            .setSmallIcon(R.drawable.ic_stat_adzan)
            .setContentTitle("Menuju ${nextPrayer.name} • ${nextPrayer.timeText}")
            .setContentText("$locName • Jadwal Sholat Hari Ini")
            .setStyle(NotificationCompat.BigTextStyle().bigText(summaryLines))
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setSilent(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setContentIntent(contentPi)
            .addAction(0, "Perbarui", refreshPi)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            builder
                .setWhen(nextPrayer.triggerAtMs)
                .setShowWhen(true)
                .setUsesChronometer(true)
                .setChronometerCountDown(true)
        }

        nm.notify(NOTIFICATION_ID_STICKY, builder.build())

        val am = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager
        if (am != null) {
            val refreshAtMs = nextPrayer.triggerAtMs + 5000L
            val autoRefreshPi = PendingIntent.getBroadcast(
                context,
                ALARM_ID_STICKY_REFRESH,
                refreshIntent,
                pendingIntentFlags()
            )
            scheduleAlarmAt(am, refreshAtMs, autoRefreshPi)
        }
    }

    private fun timeZoneFromOffset(tzOffsetHours: Double): TimeZone {
        val totalMinutes = (tzOffsetHours * 60.0).roundToInt()
        val sign = if (totalMinutes >= 0) "+" else "-"
        val absMinutes = abs(totalMinutes)
        val hours = absMinutes / 60
        val minutes = absMinutes % 60
        val id = String.format(Locale.US, "GMT%s%02d:%02d", sign, hours, minutes)
        return TimeZone.getTimeZone(id)
    }

    // Port algoritma Jean Meeus / Kemenag RI dari lib/services/prayer_time_service.dart
    fun calculateKemenagSchedule(
        year: Int,
        month: Int,
        day: Int,
        lat: Double,
        lng: Double,
        tzOffset: Double
    ): NativePrayerSchedule {
        val jd0 = gregorianToJdn(year, month, day) - 0.5

        var fajrH = 5.0
        var dhuhrH = 12.0
        var asrH = 15.0
        var maghribH = 18.0
        var ishaH = 19.0

        repeat(2) {
            fajrH = computeSunAngleTime(jd0, lat, lng, tzOffset, -20.0, fajrH, true)
            dhuhrH = computeMidDay(jd0, lng, tzOffset, dhuhrH)
            asrH = computeAsrTime(jd0, lat, lng, tzOffset, 1.0, asrH)
            maghribH = computeSunAngleTime(jd0, lat, lng, tzOffset, -0.8333, maghribH, false)
            ishaH = computeSunAngleTime(jd0, lat, lng, tzOffset, -18.0, ishaH, false)
        }

        val tz = timeZoneFromOffset(tzOffset)
        return NativePrayerSchedule(
            subuh = toNativeEntry("subuh", "Subuh", year, month, day, fajrH, 2, tz),
            dzuhur = toNativeEntry("dzuhur", "Dzuhur", year, month, day, dhuhrH, 2, tz),
            ashar = toNativeEntry("ashar", "Ashar", year, month, day, asrH, 2, tz),
            maghrib = toNativeEntry("maghrib", "Maghrib", year, month, day, maghribH, 2, tz),
            isya = toNativeEntry("isya", "Isya", year, month, day, ishaH, 2, tz)
        )
    }

    private fun toNativeEntry(
        key: String,
        name: String,
        year: Int,
        month: Int,
        day: Int,
        localHours: Double,
        ihtiyatMinutes: Int,
        tz: TimeZone
    ): NativePrayerTime {
        val totalMinutes = (localHours * 60.0).roundToInt() + ihtiyatMinutes
        val cal = Calendar.getInstance(tz).apply {
            clear()
            set(year, month - 1, day, 0, 0, 0)
            set(Calendar.MILLISECOND, 0)
            add(Calendar.MINUTE, totalMinutes)
        }
        val text = String.format(
            Locale.US,
            "%02d:%02d",
            cal.get(Calendar.HOUR_OF_DAY),
            cal.get(Calendar.MINUTE)
        )
        return NativePrayerTime(key = key, name = name, timeText = text, triggerAtMs = cal.timeInMillis)
    }

    private fun gregorianToJdn(year: Int, month: Int, day: Int): Int {
        val a = (14 - month) / 12
        val y = year + 4800 - a
        val m = month + 12 * a - 3
        return day + (153 * m + 2) / 5 + 365 * y + y / 4 - y / 100 + y / 400 - 32045
    }

    private fun sunPosition(jd: Double): Pair<Double, Double> {
        val d = jd - 2451545.0
        val g = fixAngle(357.529 + 0.98560028 * d)
        val q = fixAngle(280.459 + 0.98564736 * d)
        val l = fixAngle(q + 1.915 * sin(g * DEG2RAD) + 0.020 * sin(2 * g * DEG2RAD))
        val e = 23.439 - 0.00000036 * d

        val ra = atan2(cos(e * DEG2RAD) * sin(l * DEG2RAD), cos(l * DEG2RAD)) * RAD2DEG / 15.0
        val decl = asin(sin(e * DEG2RAD) * sin(l * DEG2RAD)) * RAD2DEG

        var eqt = q / 15.0 - fixHour(ra)
        while (eqt > 12.0) eqt -= 24.0
        while (eqt < -12.0) eqt += 24.0
        return decl to eqt
    }

    private fun computeMidDay(jd0: Double, lng: Double, tzOffset: Double, localHourGuess: Double): Double {
        val jd = jd0 - (tzOffset / 24.0) + (localHourGuess / 24.0)
        val (_, eqt) = sunPosition(jd)
        return 12.0 + tzOffset - (lng / 15.0) - eqt
    }

    private fun computeSunAngleTime(
        jd0: Double,
        lat: Double,
        lng: Double,
        tzOffset: Double,
        angleDeg: Double,
        localHourGuess: Double,
        isMorning: Boolean
    ): Double {
        val jd = jd0 - (tzOffset / 24.0) + (localHourGuess / 24.0)
        val (decl, eqt) = sunPosition(jd)
        val noon = 12.0 + tzOffset - (lng / 15.0) - eqt

        val numerator = sin(angleDeg * DEG2RAD) - sin(lat * DEG2RAD) * sin(decl * DEG2RAD)
        val denominator = cos(lat * DEG2RAD) * cos(decl * DEG2RAD)
        val cosHa = (numerator / denominator).coerceIn(-1.0, 1.0)
        val haHours = (acos(cosHa) * RAD2DEG) / 15.0

        return if (isMorning) noon - haHours else noon + haHours
    }

    private fun computeAsrTime(
        jd0: Double,
        lat: Double,
        lng: Double,
        tzOffset: Double,
        shadowFactor: Double,
        localHourGuess: Double
    ): Double {
        val jd = jd0 - (tzOffset / 24.0) + (localHourGuess / 24.0)
        val (decl, _) = sunPosition(jd)
        val angleDeg = atan(1.0 / (shadowFactor + tan(abs(lat - decl) * DEG2RAD))) * RAD2DEG
        return computeSunAngleTime(jd0, lat, lng, tzOffset, angleDeg, localHourGuess, false)
    }

    private fun fixAngle(deg: Double): Double {
        val r = deg % 360.0
        return if (r < 0) r + 360.0 else r
    }

    private fun fixHour(hour: Double): Double {
        val r = hour % 24.0
        return if (r < 0) r + 24.0 else r
    }
}
