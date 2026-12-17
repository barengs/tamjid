import '../models/sirrun_najah_model.dart' show toArabicDigits;

/// Representasi tanggal pada kalender Hijriah.
class HijriDate {
  final int year;
  final int month; // 1..12
  final int day; // 1..30

  const HijriDate({
    required this.year,
    required this.month,
    required this.day,
  });

  String get monthName => HijriCalendarService.hijriMonthsId[month - 1];

  String get arabicMonthName => HijriCalendarService.hijriMonthsArabic[month - 1];

  String formatIndonesian({bool withSuffix = true}) =>
      '$day $monthName $year${withSuffix ? ' H' : ''}';

  String formatArabic() =>
      '${toArabicDigits(day)} $arabicMonthName ${toArabicDigits(year)} هـ';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HijriDate &&
          year == other.year &&
          month == other.month &&
          day == other.day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => formatIndonesian();
}

/// Momen penting / hari besar Islam & amalan sunnah.
class HijriEvent {
  final String title;
  final String description;
  final bool isMajor;

  const HijriEvent({
    required this.title,
    required this.description,
    this.isMajor = false,
  });
}

/// Layanan kalender Hijriah (Tabular / Islamic-Civil), Pasaran Jawa, & hari besar Islam.
class HijriCalendarService {
  static const List<String> hijriMonthsId = [
    'Muharram',
    'Safar',
    'Rabiul Awal',
    'Rabiul Akhir',
    'Jumadil Awal',
    'Jumadil Akhir',
    'Rajab',
    'Sya\'ban',
    'Ramadhan',
    'Syawal',
    'Dzulqa\'dah',
    'Dzulhijjah',
  ];

  static const List<String> hijriMonthsArabic = [
    'مُحَرَّم',
    'صَفَر',
    'رَبِيعُ الْأَوَّل',
    'رَبِيعُ الثَّانِي',
    'جُمَادَى الْأُولَى',
    'جُمَادَى الْآخِرَة',
    'رَجَب',
    'شَعْبَان',
    'رَمَضَان',
    'شَوَّال',
    'ذُو الْقَعْدَة',
    'ذُو الْحِجَّة',
  ];

  static const List<String> gregorianMonthsId = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> gregorianMonthsShort = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static const List<String> weekdaysId = [
    'Ahad',
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
  ];

  static const List<String> weekdaysShort = [
    'Ahd',
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
  ];

  static const List<String> pasaranJawa = [
    'Legi',
    'Pahing',
    'Pon',
    'Wage',
    'Kliwon',
  ];

  /// Mengonversi tanggal Masehi menjadi Julian Day Number (JDN).
  static int gregorianToJdn(int year, int month, int day) {
    final a = (14 - month) ~/ 12;
    final y = year + 4800 - a;
    final m = month + 12 * a - 3;
    return day +
        ((153 * m + 2) ~/ 5) +
        365 * y +
        (y ~/ 4) -
        (y ~/ 100) +
        (y ~/ 400) -
        32045;
  }

  /// Mengonversi Julian Day Number (JDN) menjadi tanggal Masehi (jam 00:00).
  static DateTime jdnToGregorian(int jdn) {
    final a = jdn + 32044;
    final b = (4 * a + 3) ~/ 146097;
    final c = a - ((146097 * b) ~/ 4);
    final d = (4 * c + 3) ~/ 1461;
    final e = c - ((1461 * d) ~/ 4);
    final m = (5 * e + 2) ~/ 153;
    final day = e - ((153 * m + 2) ~/ 5) + 1;
    final month = m + 3 - 12 * (m ~/ 10);
    final year = 100 * b + d - 4800 + (m ~/ 10);
    return DateTime(year, month, day);
  }

  /// Mengonversi Julian Day Number (JDN) menjadi tanggal Hijriah (Islamic-Civil).
  static HijriDate jdnToHijri(int jdn) {
    final l = jdn - 1948440 + 10632;
    final n = (l - 1) ~/ 10631;
    final l2 = l - 10631 * n + 354;
    final j = ((10985 - l2) ~/ 5316) * ((50 * l2) ~/ 17719) +
        (l2 ~/ 5670) * ((43 * l2) ~/ 15238);
    final l3 = l2 -
        ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) -
        (j ~/ 16) * ((15238 * j) ~/ 43) +
        29;
    final month = (24 * l3) ~/ 709;
    final day = l3 - ((709 * month) ~/ 24);
    final year = 30 * n + j - 30;
    return HijriDate(year: year, month: month, day: day);
  }

  /// Mengonversi tanggal Hijriah menjadi Julian Day Number (JDN).
  static int hijriToJdn(int year, int month, int day) {
    return ((11 * year + 3) ~/ 30) +
        354 * year +
        30 * month -
        ((month - 1) ~/ 2) +
        day +
        1948440 -
        385;
  }

  /// Mengonversi DateTime Masehi menjadi HijriDate dengan koreksi hilal (hari).
  static HijriDate fromGregorian(DateTime date, {int dayOffset = 0}) {
    final jdn = gregorianToJdn(date.year, date.month, date.day) + dayOffset;
    return jdnToHijri(jdn);
  }

  /// Mengonversi HijriDate menjadi DateTime Masehi dengan koreksi hilal (hari).
  static DateTime toGregorian(HijriDate hijri, {int dayOffset = 0}) {
    final jdn = hijriToJdn(hijri.year, hijri.month, hijri.day) - dayOffset;
    return jdnToGregorian(jdn);
  }

  /// Jumlah hari pada bulan Hijriah tertentu (29 atau 30 hari).
  static int daysInHijriMonth(int year, int month) {
    final startJdn = hijriToJdn(year, month, 1);
    final nextYear = month == 12 ? year + 1 : year;
    final nextMonth = month == 12 ? 1 : month + 1;
    final nextJdn = hijriToJdn(nextYear, nextMonth, 1);
    return nextJdn - startJdn;
  }

  /// Nama hari Indonesia (Ahad = 0 .. Sabtu = 6), indeks berbasis DateTime.weekday.
  static String weekdayName(DateTime date) {
    return weekdaysId[date.weekday % 7];
  }

  /// Nama Pasaran Jawa (Legi, Pahing, Pon, Wage, Kliwon) dari tanggal Masehi.
  static String pasaranName(DateTime date) {
    final jdn = gregorianToJdn(date.year, date.month, date.day);
    return pasaranJawa[((jdn % 5) + 5) % 5];
  }

  static String formatGregorianLong(DateTime date) {
    return '${date.day} ${gregorianMonthsId[date.month - 1]} ${date.year}';
  }

  static String formatGregorianFullWithPasaran(DateTime date) {
    return '${weekdayName(date)} ${pasaranName(date)}, ${formatGregorianLong(date)}';
  }

  /// Daftar momen penting Islam dan amalan sunnah pada tanggal tertentu.
  static List<HijriEvent> eventsForDate(HijriDate hijri, DateTime gregorian) {
    final events = <HijriEvent>[];
    final m = hijri.month;
    final d = hijri.day;

    if (m == 1 && d == 1) {
      events.add(const HijriEvent(
        title: 'Tahun Baru Islam',
        description: '1 Muharram, awal tahun kalender Hijriah.',
        isMajor: true,
      ));
    } else if (m == 1 && d == 9) {
      events.add(const HijriEvent(
        title: 'Puasa Tasu\'a',
        description: 'Puasa sunnah 9 Muharram mengiringi puasa Asyura.',
        isMajor: true,
      ));
    } else if (m == 1 && d == 10) {
      events.add(const HijriEvent(
        title: 'Hari Asyura (Puasa Asyura)',
        description: '10 Muharram, disunnahkan berpuasa dan memperbanyak amal.',
        isMajor: true,
      ));
    } else if (m == 3 && d == 12) {
      events.add(const HijriEvent(
        title: 'Maulid Nabi Muhammad SAW',
        description: '12 Rabiul Awal, peringatan kelahiran Rasulullah SAW.',
        isMajor: true,
      ));
    } else if (m == 7 && d == 27) {
      events.add(const HijriEvent(
        title: 'Isra\' Mi\'raj Nabi Muhammad SAW',
        description: '27 Rajab, peristiwa perjalanan malam & perintah shalat.',
        isMajor: true,
      ));
    } else if (m == 8 && d == 15) {
      events.add(const HijriEvent(
        title: 'Nisfu Sya\'ban',
        description: '15 Sya\'ban, malam penuh ampunan & dianjurkan berdoa/puasa.',
        isMajor: true,
      ));
    } else if (m == 9 && d == 1) {
      events.add(const HijriEvent(
        title: 'Awal Ramadhan',
        description: '1 Ramadhan, dimulainya ibadah puasa wajib Ramadhan.',
        isMajor: true,
      ));
    } else if (m == 9 && d == 17) {
      events.add(const HijriEvent(
        title: 'Nuzulul Qur\'an',
        description: '17 Ramadhan, malam turunnya permulaan Al-Qur\'an.',
        isMajor: true,
      ));
    } else if (m == 10 && d == 1) {
      events.add(const HijriEvent(
        title: 'Hari Raya Idul Fitri',
        description: '1 Syawal, hari kemenangan umat Islam (haram berpuasa).',
        isMajor: true,
      ));
    } else if (m == 12 && d == 9) {
      events.add(const HijriEvent(
        title: 'Puasa Arafah (Wukuf)',
        description: '9 Dzulhijjah, puasa sunnah utama bagi yang tidak berhaji.',
        isMajor: true,
      ));
    } else if (m == 12 && d == 10) {
      events.add(const HijriEvent(
        title: 'Hari Raya Idul Adha',
        description: '10 Dzulhijjah, hari raya kurban (haram berpuasa).',
        isMajor: true,
      ));
    } else if (m == 12 && d >= 11 && d <= 13) {
      events.add(const HijriEvent(
        title: 'Hari Tasyrik',
        description: '11–13 Dzulhijjah, hari makan minum & takbir (haram berpuasa).',
        isMajor: true,
      ));
    }

    // Puasa Ayyamul Bidh: tanggal 13, 14, 15 tiap bulan (kecuali 13 Dzulhijjah / Hari Tasyrik)
    if (d >= 13 && d <= 15 && !(m == 12 && d == 13) && m != 9) {
      events.add(const HijriEvent(
        title: 'Puasa Sunnah Ayyamul Bidh',
        description: 'Puasa pertengahan bulan Hijriah tanggal 13, 14, dan 15.',
      ));
    }

    // Puasa Sunnah Senin / Kamis (selain Ramadhan & hari terlarang puasa)
    final isForbiddenDay =
        (m == 10 && d == 1) || (m == 12 && d >= 10 && d <= 13);
    if (!isForbiddenDay && m != 9) {
      if (gregorian.weekday == DateTime.monday) {
        events.add(const HijriEvent(
          title: 'Puasa Sunnah Senin',
          description: 'Hari Senin, disunnahkan berpuasa dan amal diangkat.',
        ));
      } else if (gregorian.weekday == DateTime.thursday) {
        events.add(const HijriEvent(
          title: 'Puasa Sunnah Kamis',
          description: 'Hari Kamis, disunnahkan berpuasa dan amal diangkat.',
        ));
      }
    }

    return events;
  }
}
