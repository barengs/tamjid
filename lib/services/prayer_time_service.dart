import 'dart:math' as math;

import 'hijri_calendar_service.dart';

class PrayerTimeEntry {
  final String key;
  final String name;
  final String arabicName;
  final DateTime time;

  const PrayerTimeEntry({
    required this.key,
    required this.name,
    required this.arabicName,
    required this.time,
  });
}

class NextPrayerInfo {
  final PrayerTimeEntry entry;
  final Duration remaining;

  const NextPrayerInfo({
    required this.entry,
    required this.remaining,
  });
}

class PrayerSchedule {
  final DateTime date;
  final DateTime imsak;
  final DateTime subuh;
  final DateTime terbit;
  final DateTime dhuha;
  final DateTime dzuhur;
  final DateTime ashar;
  final DateTime maghrib;
  final DateTime isya;

  const PrayerSchedule({
    required this.date,
    required this.imsak,
    required this.subuh,
    required this.terbit,
    required this.dhuha,
    required this.dzuhur,
    required this.ashar,
    required this.maghrib,
    required this.isya,
  });

  List<PrayerTimeEntry> get entries => [
        PrayerTimeEntry(
          key: 'imsak',
          name: 'Imsak',
          arabicName: 'الْإِمْسَاك',
          time: imsak,
        ),
        PrayerTimeEntry(
          key: 'subuh',
          name: 'Subuh',
          arabicName: 'الصُّبْح',
          time: subuh,
        ),
        PrayerTimeEntry(
          key: 'terbit',
          name: 'Terbit',
          arabicName: 'الشُّرُوق',
          time: terbit,
        ),
        PrayerTimeEntry(
          key: 'dhuha',
          name: 'Dhuha',
          arabicName: 'الضُّحَى',
          time: dhuha,
        ),
        PrayerTimeEntry(
          key: 'dzuhur',
          name: 'Dzuhur',
          arabicName: 'الظُّهْر',
          time: dzuhur,
        ),
        PrayerTimeEntry(
          key: 'ashar',
          name: 'Ashar',
          arabicName: 'الْعَصْر',
          time: ashar,
        ),
        PrayerTimeEntry(
          key: 'maghrib',
          name: 'Maghrib',
          arabicName: 'الْمَغْرِب',
          time: maghrib,
        ),
        PrayerTimeEntry(
          key: 'isya',
          name: 'Isya',
          arabicName: 'الْعِشَاء',
          time: isya,
        ),
      ];

  /// Sholat wajib berikutnya (Subuh, Dzuhur, Ashar, Maghrib, Isya) pada hari jadwal ini.
  NextPrayerInfo? nextPrayer(DateTime now) {
    final obligatory = [
      PrayerTimeEntry(
        key: 'subuh',
        name: 'Subuh',
        arabicName: 'الصُّبْح',
        time: subuh,
      ),
      PrayerTimeEntry(
        key: 'dzuhur',
        name: 'Dzuhur',
        arabicName: 'الظُّهْر',
        time: dzuhur,
      ),
      PrayerTimeEntry(
        key: 'ashar',
        name: 'Ashar',
        arabicName: 'الْعَصْر',
        time: ashar,
      ),
      PrayerTimeEntry(
        key: 'maghrib',
        name: 'Maghrib',
        arabicName: 'الْمَغْرِب',
        time: maghrib,
      ),
      PrayerTimeEntry(
        key: 'isya',
        name: 'Isya',
        arabicName: 'الْعِشَاء',
        time: isya,
      ),
    ];

    for (final item in obligatory) {
      if (item.time.isAfter(now)) {
        return NextPrayerInfo(
          entry: item,
          remaining: item.time.difference(now),
        );
      }
    }
    return null;
  }
}

/// Kalkulasi jadwal sholat menggunakan algoritma Jean Meeus / PrayTimes
/// dengan parameter standar Kementerian Agama RI (Kemenag RI).
class PrayerTimeService {
  static const double _deg2Rad = math.pi / 180.0;
  static const double _rad2Deg = 180.0 / math.pi;

  /// Menghitung jadwal sholat untuk tanggal & koordinat tertentu (standar Kemenag RI).
  static PrayerSchedule calculate({
    required DateTime date,
    required double lat,
    required double lng,
    required double tzOffset,
  }) {
    final cleanDate = DateTime(date.year, date.month, date.day);
    final jd0 = HijriCalendarService.gregorianToJdn(
          cleanDate.year,
          cleanDate.month,
          cleanDate.day,
        ) -
        0.5;

    // Tebakan awal jam lokal (0..24)
    double fajrH = 5.0;
    double sunriseH = 6.0;
    double dhuhaH = 6.5;
    double dhuhrH = 12.0;
    double asrH = 15.0;
    double maghribH = 18.0;
    double ishaH = 19.0;

    // 2 iterasi untuk akurasi posisi matahari per waktu sholat
    for (var iter = 0; iter < 2; iter++) {
      fajrH = _computeSunAngleTime(
        jd0: jd0,
        lat: lat,
        lng: lng,
        tzOffset: tzOffset,
        angleDeg: -20.0,
        localHourGuess: fajrH,
        isMorning: true,
      );
      sunriseH = _computeSunAngleTime(
        jd0: jd0,
        lat: lat,
        lng: lng,
        tzOffset: tzOffset,
        angleDeg: -0.8333,
        localHourGuess: sunriseH,
        isMorning: true,
      );
      dhuhaH = _computeSunAngleTime(
        jd0: jd0,
        lat: lat,
        lng: lng,
        tzOffset: tzOffset,
        angleDeg: 4.5,
        localHourGuess: dhuhaH,
        isMorning: true,
      );
      dhuhrH = _computeMidDay(
        jd0: jd0,
        lng: lng,
        tzOffset: tzOffset,
        localHourGuess: dhuhrH,
      );
      asrH = _computeAsrTime(
        jd0: jd0,
        lat: lat,
        lng: lng,
        tzOffset: tzOffset,
        shadowFactor: 1.0, // Madzhab Syafi'i / Kemenag RI
        localHourGuess: asrH,
      );
      maghribH = _computeSunAngleTime(
        jd0: jd0,
        lat: lat,
        lng: lng,
        tzOffset: tzOffset,
        angleDeg: -0.8333,
        localHourGuess: maghribH,
        isMorning: false,
      );
      ishaH = _computeSunAngleTime(
        jd0: jd0,
        lat: lat,
        lng: lng,
        tzOffset: tzOffset,
        angleDeg: -18.0,
        localHourGuess: ishaH,
        isMorning: false,
      );
    }

    // Konversi jam desimal ke DateTime + Ihtiyat Kemenag RI (±2 menit)
    final subuh = _toLocalDateTime(cleanDate, fajrH, ihtiyatMinutes: 2);
    final imsak = subuh.subtract(const Duration(minutes: 10));
    final terbit = _toLocalDateTime(cleanDate, sunriseH, ihtiyatMinutes: -2);
    final dhuha = _toLocalDateTime(cleanDate, dhuhaH, ihtiyatMinutes: 0);
    final dzuhur = _toLocalDateTime(cleanDate, dhuhrH, ihtiyatMinutes: 2);
    final ashar = _toLocalDateTime(cleanDate, asrH, ihtiyatMinutes: 2);
    final maghrib = _toLocalDateTime(cleanDate, maghribH, ihtiyatMinutes: 2);
    final isya = _toLocalDateTime(cleanDate, ishaH, ihtiyatMinutes: 2);

    return PrayerSchedule(
      date: cleanDate,
      imsak: imsak,
      subuh: subuh,
      terbit: terbit,
      dhuha: dhuha,
      dzuhur: dzuhur,
      ashar: ashar,
      maghrib: maghrib,
      isya: isya,
    );
  }

  static DateTime _toLocalDateTime(
    DateTime cleanDate,
    double localHours, {
    required int ihtiyatMinutes,
  }) {
    final totalMinutes = (localHours * 60.0).round() + ihtiyatMinutes;
    return cleanDate.add(Duration(minutes: totalMinutes));
  }

  static ({double decl, double eqt}) _sunPosition(double jd) {
    final d = jd - 2451545.0;
    final g = _fixAngle(357.529 + 0.98560028 * d);
    final q = _fixAngle(280.459 + 0.98564736 * d);
    final l = _fixAngle(
      q + 1.915 * math.sin(g * _deg2Rad) + 0.020 * math.sin(2 * g * _deg2Rad),
    );
    final e = 23.439 - 0.00000036 * d;

    final ra = math.atan2(
          math.cos(e * _deg2Rad) * math.sin(l * _deg2Rad),
          math.cos(l * _deg2Rad),
        ) *
        _rad2Deg /
        15.0;
    final decl =
        math.asin(math.sin(e * _deg2Rad) * math.sin(l * _deg2Rad)) * _rad2Deg;

    var eqt = q / 15.0 - _fixHour(ra);
    while (eqt > 12.0) {
      eqt -= 24.0;
    }
    while (eqt < -12.0) {
      eqt += 24.0;
    }
    return (decl: decl, eqt: eqt);
  }

  static double _computeMidDay({
    required double jd0,
    required double lng,
    required double tzOffset,
    required double localHourGuess,
  }) {
    final jd = jd0 - (tzOffset / 24.0) + (localHourGuess / 24.0);
    final sun = _sunPosition(jd);
    return 12.0 + tzOffset - (lng / 15.0) - sun.eqt;
  }

  static double _computeSunAngleTime({
    required double jd0,
    required double lat,
    required double lng,
    required double tzOffset,
    required double angleDeg,
    required double localHourGuess,
    required bool isMorning,
  }) {
    final jd = jd0 - (tzOffset / 24.0) + (localHourGuess / 24.0);
    final sun = _sunPosition(jd);
    final noon = 12.0 + tzOffset - (lng / 15.0) - sun.eqt;

    final numerator = math.sin(angleDeg * _deg2Rad) -
        math.sin(lat * _deg2Rad) * math.sin(sun.decl * _deg2Rad);
    final denominator =
        math.cos(lat * _deg2Rad) * math.cos(sun.decl * _deg2Rad);
    final cosHa = (numerator / denominator).clamp(-1.0, 1.0);
    final haHours = (math.acos(cosHa) * _rad2Deg) / 15.0;

    return isMorning ? (noon - haHours) : (noon + haHours);
  }

  static double _computeAsrTime({
    required double jd0,
    required double lat,
    required double lng,
    required double tzOffset,
    required double shadowFactor,
    required double localHourGuess,
  }) {
    final jd = jd0 - (tzOffset / 24.0) + (localHourGuess / 24.0);
    final sun = _sunPosition(jd);
    final angleDeg = math.atan(
          1.0 / (shadowFactor + math.tan((lat - sun.decl).abs() * _deg2Rad)),
        ) *
        _rad2Deg;

    return _computeSunAngleTime(
      jd0: jd0,
      lat: lat,
      lng: lng,
      tzOffset: tzOffset,
      angleDeg: angleDeg,
      localHourGuess: localHourGuess,
      isMorning: false,
    );
  }

  static double _fixAngle(double deg) {
    final r = deg % 360.0;
    return r < 0 ? r + 360.0 : r;
  }

  static double _fixHour(double hour) {
    final r = hour % 24.0;
    return r < 0 ? r + 24.0 : r;
  }

  static String formatHm(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  static String formatCountdown(Duration duration) {
    final totalSecs = duration.inSeconds < 0 ? 0 : duration.inSeconds;
    final h = totalSecs ~/ 3600;
    final m = (totalSecs % 3600) ~/ 60;
    final s = totalSecs % 60;
    return '${h.toString().padLeft(2, '0')}:'
        '${m.toString().padLeft(2, '0')}:'
        '${s.toString().padLeft(2, '0')}';
  }
}
