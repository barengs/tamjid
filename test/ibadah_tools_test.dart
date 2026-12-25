import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tamjid/screens/ibadah/hijri_calendar_screen.dart';
import 'package:tamjid/screens/ibadah/prayer_times_screen.dart';
import 'package:tamjid/screens/ibadah/qibla_compass_screen.dart';
import 'package:tamjid/services/hijri_calendar_service.dart';
import 'package:tamjid/services/ibadah_location_service.dart';
import 'package:tamjid/services/nearby_mosque_service.dart';
import 'package:tamjid/services/prayer_time_service.dart';
import 'package:tamjid/services/qibla_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const locationChannel = MethodChannel('id.or.tamjid.mobile/location');
  final openedUrls = <String>[];

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    openedUrls.clear();
    NearbyMosqueService.debugFetcher = null;
    NearbyMosqueService.clearCache();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(locationChannel, (call) async {
      if (call.method == 'isCompassAvailable') {
        return false;
      }
      if (call.method == 'openExternalUrl') {
        final args = call.arguments as Map?;
        if (args?['url'] != null) {
          openedUrls.add(args!['url'].toString());
        }
        return true;
      }
      return null;
    });
  });

  tearDown(() {
    NearbyMosqueService.debugFetcher = null;
    NearbyMosqueService.clearCache();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(locationChannel, null);
  });

  test('HijriCalendarService converts dates, pasaran Jawa, and events accurately', () {
    final ramadhan1446 = HijriCalendarService.fromGregorian(DateTime(2025, 3, 1));
    expect(ramadhan1446.year, 1446);
    expect(ramadhan1446.month, 9);
    expect(ramadhan1446.day, 1);
    expect(ramadhan1446.formatIndonesian(), '1 Ramadhan 1446 H');

    // Pasaran Jawa checks
    expect(HijriCalendarService.pasaranName(DateTime(1945, 8, 17)), 'Legi');
    expect(HijriCalendarService.pasaranName(DateTime(2025, 3, 1)), 'Pahing');

    // Round-trip & offset checks
    for (final d in [
      DateTime(2025, 3, 1),
      DateTime(2026, 12, 17),
      DateTime(2026, 3, 20),
    ]) {
      final h = HijriCalendarService.fromGregorian(d);
      final back = HijriCalendarService.toGregorian(h);
      expect(back, d);

      final shifted = HijriCalendarService.fromGregorian(d, dayOffset: 1);
      final shiftedBack = HijriCalendarService.toGregorian(shifted, dayOffset: 1);
      expect(shiftedBack, d);
    }

    // Days in Hijri month must be 29 or 30
    for (var m = 1; m <= 12; m++) {
      final days = HijriCalendarService.daysInHijriMonth(1448, m);
      expect(days == 29 || days == 30, isTrue);
    }

    // Events
    final muharramEvents = HijriCalendarService.eventsForDate(
      const HijriDate(year: 1448, month: 1, day: 1),
      DateTime(2026, 6, 16),
    );
    expect(muharramEvents.any((e) => e.title == 'Tahun Baru Islam'), isTrue);

    final ayyamulEvents = HijriCalendarService.eventsForDate(
      const HijriDate(year: 1448, month: 7, day: 13),
      DateTime(2026, 12, 23),
    );
    expect(
      ayyamulEvents.any((e) => e.title.contains('Ayyamul Bidh')),
      isTrue,
    );
  });

  test('PrayerTimeService computes Kemenag RI schedule in chronological order', () {
    const pamekasan = IbadahLocationService.defaultLocation;
    final sched = PrayerTimeService.calculate(
      date: DateTime(2026, 12, 17),
      lat: pamekasan.lat,
      lng: pamekasan.lng,
      tzOffset: pamekasan.tzOffset,
    );

    expect(sched.imsak.isBefore(sched.subuh), isTrue);
    expect(sched.subuh.difference(sched.imsak), const Duration(minutes: 10));
    expect(sched.subuh.isBefore(sched.terbit), isTrue);
    expect(sched.terbit.isBefore(sched.dhuha), isTrue);
    expect(sched.dhuha.isBefore(sched.dzuhur), isTrue);
    expect(sched.dzuhur.isBefore(sched.ashar), isTrue);
    expect(sched.ashar.isBefore(sched.maghrib), isTrue);
    expect(sched.maghrib.isBefore(sched.isya), isTrue);

    // Sanity-check jam WIB Pamekasan di bulan Desember
    expect(sched.subuh.hour, inInclusiveRange(3, 4));
    expect(sched.dzuhur.hour, 11);
    expect(sched.ashar.hour, 14);
    expect(sched.maghrib.hour, 17);
    expect(sched.isya.hour, inInclusiveRange(18, 19));
  });

  test('QiblaService computes accurate bearing and distance to Kaaba', () {
    final pamekasanBearing = QiblaService.calculateQiblaBearing(-7.0750, 113.4333);
    expect(pamekasanBearing, inInclusiveRange(292.0, 296.0));
    expect(QiblaService.cardinalDirection(pamekasanBearing), 'Barat Laut');

    final jakartaBearing = QiblaService.calculateQiblaBearing(-6.1865, 106.8341);
    expect(jakartaBearing, inInclusiveRange(293.0, 297.0));

    final distanceKm = QiblaService.calculateDistanceToKaabaKm(-7.0750, 113.4333);
    expect(distanceKm, inInclusiveRange(8400.0, 8900.0));

    expect(QiblaService.shortestAngleDiff(350, 10), closeTo(20.0, 0.001));
    expect(QiblaService.shortestAngleDiff(10, 350), closeTo(-20.0, 0.001));
  });

  testWidgets('HijriCalendarScreen renders grid, navigates months, and opens hilal offset sheet', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: HijriCalendarScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Kalender Hijriah'), findsOneWidget);
    expect(find.text('Ayyamul Bidh'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.chevron_right_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Koreksi Tanggal Hijriah (Hilal)'), findsOneWidget);
    await tester.tap(find.text('+1 Hari'));
    await tester.pumpAndSettle();

    expect(find.text('Koreksi +1 hr'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Detail Tanggal Terpilih'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Detail Tanggal Terpilih'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('PrayerTimesScreen renders 8 prayer times, allows city change, and disposes timer cleanly', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: PrayerTimesScreen()));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Jadwal Sholat'), findsOneWidget);
    expect(find.text('Pamekasan (Panyeppen) (WIB)'), findsOneWidget);
    expect(find.text('Imsak'), findsOneWidget);
    expect(find.text('Subuh'), findsWidgets);
    expect(find.text('Terbit'), findsOneWidget);
    expect(find.text('Dhuha'), findsOneWidget);
    expect(find.text('Dzuhur'), findsWidgets);
    expect(find.text('Ashar'), findsWidgets);
    expect(find.text('Maghrib'), findsWidgets);
    expect(find.text('Isya'), findsWidgets);

    // Pilih kota Surabaya lewat bottom sheet
    await tester.tap(find.byIcon(Icons.location_city_rounded));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Pilih Kota / Wilayah'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Surabaya');
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.text('Surabaya').last);
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Surabaya (WIB)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('NearbyMosqueService parses Overpass nodes & ways, computes distance/bearing, and sorts nearest first', () {
    final parsed = NearbyMosqueService.parseOverpassResponse(
      {
        'elements': [
          {
            'type': 'way',
            'id': 200,
            'center': {'lat': -7.0650, 'lon': 113.4450},
            'tags': {
              'name': 'Masjid Agung Jauh',
              'addr:street': 'Jl. Raya Pamekasan',
              'addr:city': 'Pamekasan',
            },
          },
          {
            'type': 'node',
            'id': 100,
            'lat': -7.0720,
            'lon': 113.4350,
            'tags': {
              'name': 'Masjid Jami Al-Miftah',
              'addr:village': 'Palengaan',
            },
          },
        ],
      },
      originLat: -7.0750,
      originLng: 113.4333,
    );

    expect(parsed.length, 2);
    expect(parsed[0].name, 'Masjid Jami Al-Miftah');
    expect(parsed[0].distanceMeters, lessThan(parsed[1].distanceMeters));
    expect(parsed[0].formattedDistance, endsWith(' m'));
    expect(parsed[1].formattedDistance, endsWith(' km'));
    expect(parsed[0].address, 'Palengaan');
    expect(parsed[1].address, 'Jl. Raya Pamekasan, Pamekasan');
  });

  testWidgets('QiblaCompassScreen handles missing compass sensor, renders nearby mosques, opens route, and switches city', (tester) async {
    final fetcherCalls = <(double, double, int)>[];
    NearbyMosqueService.debugFetcher = (lat, lng, radius) async {
      fetcherCalls.add((lat, lng, radius));
      if (lat > -6.5) {
        return const [
          NearbyMosque(
            id: 'node_jkt',
            name: 'Masjid Istiqlal',
            address: 'Sawah Besar, Jakarta Pusat',
            lat: -6.1702,
            lng: 106.8314,
            distanceMeters: 1850,
            bearingDeg: 350,
          ),
        ];
      }
      return const [
        NearbyMosque(
          id: 'node_pmk',
          name: 'Masjid Jami Panyeppen',
          address: 'Potoan Laok, Palengaan',
          lat: -7.0725,
          lng: 113.4342,
          distanceMeters: 295,
          bearingDeg: 20,
        ),
      ];
    };

    await tester.pumpWidget(const MaterialApp(home: QiblaCompassScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Kompas Kiblat'), findsOneWidget);
    expect(find.text('Pamekasan (Panyeppen)'), findsOneWidget);
    expect(find.text('Arah Kiblat'), findsOneWidget);
    expect(find.text("Jarak Ka'bah"), findsOneWidget);
    expect(find.textContaining('Mode Statis'), findsOneWidget);

    // Scroll ke section Masjid Terdekat & uji tampilannya
    await tester.scrollUntilVisible(
      find.text('Masjid Jami Panyeppen'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Masjid Terdekat'), findsOneWidget);
    expect(find.text('Masjid Jami Panyeppen'), findsOneWidget);
    expect(find.text('295 m • Utara'), findsOneWidget);

    // Ketuk tombol Rute dan pastikan MethodChannel openExternalUrl dipanggil
    await tester.ensureVisible(find.text('Rute').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rute').first);
    await tester.pumpAndSettle();
    expect(openedUrls.length, 1);
    expect(openedUrls.first, contains('google.com/maps/dir/'));

    // Ubah radius menjadi 10 km
    await tester.tap(find.text('10 km'));
    await tester.pumpAndSettle();
    expect(fetcherCalls.any((c) => c.$3 == 10000), isTrue);

    // Ganti kota ke Jakarta Pusat & muat ulang masjid terdekat
    await tester.tap(find.byIcon(Icons.location_city_rounded));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Jakarta');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jakarta Pusat'));
    await tester.pumpAndSettle();

    expect(find.text('Masjid Istiqlal'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Jakarta Pusat'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Jakarta Pusat'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('PrayerTimesScreen renders Audio & Notifikasi Adzan, sticky top bar toggle, and prayer bell toggles', (tester) async {
    const adzanChannel = MethodChannel('id.or.tamjid.mobile/adzan');
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(adzanChannel, (call) async {
      calls.add(call);
      if (call.method == 'syncAdzanConfig') return 5;
      return true;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(adzanChannel, null);
    });

    await tester.pumpWidget(const MaterialApp(home: PrayerTimesScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Audio & Notifikasi Adzan'), findsOneWidget);
    expect(find.text('Tampilkan Jadwal di Top Bar'), findsOneWidget);
    expect(find.text('Putar Audio Adzan'), findsOneWidget);
    expect(find.byType(Switch), findsNWidgets(2));

    // Toggle master switch ON -> syncAdzanConfig
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(calls.any((c) => c.method == 'syncAdzanConfig'), isTrue);
    expect(find.textContaining('5 pengingat waktu sholat terjadwal'), findsOneWidget);

    // Toggle sticky top bar switch ON -> syncAdzanConfig with stickyBarEnabled: true
    await tester.tap(find.byType(Switch).at(1));
    await tester.pumpAndSettle();
    expect(
      calls.any(
        (c) =>
            c.method == 'syncAdzanConfig' &&
            (c.arguments as Map)['stickyBarEnabled'] == true,
      ),
      isTrue,
    );
    expect(
      find.text('Aktif — tampil permanen dengan hitung mundur di status bar'),
      findsOneWidget,
    );

    // Preview play & stop
    await tester.tap(find.text('Putar Audio Adzan'));
    await tester.pumpAndSettle();
    expect(calls.any((c) => c.method == 'playAdzanPreview'), isTrue);
    expect(find.text('Hentikan Audio Adzan'), findsOneWidget);

    await tester.tap(find.text('Hentikan Audio Adzan'));
    await tester.pumpAndSettle();
    expect(calls.any((c) => c.method == 'stopAdzanPreview'), isTrue);

    expect(tester.takeException(), isNull);
  });
}
