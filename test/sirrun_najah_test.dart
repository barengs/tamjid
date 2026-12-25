import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tamjid/models/sirrun_najah_model.dart';
import 'package:tamjid/screens/amalan/daily_practices_screen.dart';
import 'package:tamjid/screens/amalan/sirrun_najah_reader_screen.dart';
import 'package:tamjid/screens/amalan/sirrun_najah_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('SirrunNajahRepository loads revised 4 books and 29 sections from asset', () async {
    SirrunNajahRepository.clearCache();
    final doc = await SirrunNajahRepository.load();

    expect(doc.metadata.title, 'Rahasia Sukses dan Selamat');
    expect(
      doc.metadata.institution,
      'Pondok Pesantren Miftahul Ulum Panyeppen, Palengaan, Pamekasan, Madura',
    );
    expect(doc.metadata.totalPages, 206);
    expect(doc.books.length, 4);
    expect(doc.flatEntries.length, 29);

    // Kitab 1 revisions
    expect(
      doc.books[0].title,
      "Salah satu Kaifiyah amalan Yâsîn, Ar-Rohmân, Wâqi'ah dan Tabârok",
    );
    final sec1 = doc.flatEntries[0].section;
    expect(sec1.title, 'Kaifiyah dan Khasiat amalan Surat Yâsîn');
    expect(sec1.arabicTitle, 'كَيْفِيَّةُ وَخَاصِيَّةُ سُورَةِ يٰسٓ');

    final sec2 = doc.flatEntries[1].section;
    expect(sec2.title, 'Tawassul Al-Fatihah');
    expect(sec2.arabicTitle, 'التَّوَسُّلُ بِسُورَةِ الْفَاتِحَةِ');
    final tawasulItems = sec2.raw['items'] as List;
    expect(tawasulItems.length, 6);
    expect(
      (tawasulItems[4] as Map)['title'],
      "Asma'ul Masyayikh Ma'had Miftahul Ulum Panyeppen Pamekasan",
    );

    final yasin = doc.flatEntries[doc.indexOfSectionId('surah-yasin')].section;
    final yasinAyahs = (yasin.raw['ayahs'] as List).cast<Map>();
    expect(yasinAyahs.firstWhere((a) => a['ayah'] == 1)['note'], 'Dibaca 7 kali tanpa nafas.');
    expect(yasinAyahs.firstWhere((a) => a['ayah'] == 8)['note'], 'Ayat 8 dan 9 dibaca 3 kali tanpa nafas.');
    expect(yasinAyahs.firstWhere((a) => a['ayah'] == 9)['note'], 'Ayat 8 dan 9 dibaca 3 kali tanpa nafas.');
    expect(yasinAyahs.firstWhere((a) => a['ayah'] == 58)['note'], 'Dibaca 7 kali.');

    final rahman = doc.flatEntries[doc.indexOfSectionId('surah-ar-rahman')].section;
    final rahmanAyahs = (rahman.raw['ayahs'] as List).cast<Map>();
    expect(rahmanAyahs.firstWhere((a) => a['ayah'] == 35)['note'], 'Dibaca 3 kali tanpa nafas.');

    final shalawatDoa = doc.flatEntries[doc.indexOfSectionId('shalawat-doa-utama')].section;
    expect(shalawatDoa.title, 'Sholawat dan Doa Surat Yâsîn');
    final hamdalahArabic = ((shalawatDoa.raw['items'] as List)[1] as Map)['arabic'].toString();
    expect(hamdalahArabic.contains('لِجَلَالِ وَجْهِكَ'), isTrue);
    expect(hamdalahArabic.contains('لِجَلَالِكَ وَجْهِكَ'), isFalse);

    final doaWt = doc.flatEntries[doc.indexOfSectionId('doa-waqiah-tabarak')].section;
    final doaWtItems = (doaWt.raw['items'] as List).cast<Map>();
    expect(doaWtItems.any((it) => it['id'] == 'doa-penutup-3x' && it['repeat'] == 3), isTrue);

    final khatimah = doc.flatEntries[doc.indexOfSectionId('khatimah')].section;
    final khatimahItems = (khatimah.raw['items'] as List).cast<Map>();
    expect(khatimahItems.length, 3);
    expect(khatimahItems.any((it) => it['title'] == 'Penutup Doa'), isFalse);

    final adab = doc.flatEntries[doc.indexOfSectionId('adab-dan-syarat-doa')].section;
    expect(adab.title, 'Adab-adab Berdoa dan Syarat Terkabulnya Doa');

    // Kitab 2 revisions
    final hirzi = doc.flatEntries[doc.indexOfSectionId('bacaan-ayatul-hirzi')].section;
    expect(hirzi.title, 'Bacaan Ayatul Hirzi wal Harsi');
    final basmalahCount = (hirzi.raw['groups'] as List)
        .cast<Map>()
        .where((g) => (g['bismillah'] ?? '').toString().isNotEmpty)
        .length;
    expect(basmalahCount, 8);

    final santri = doc.flatEntries[doc.indexOfSectionId('hikmah-santri')].section;
    expect(santri.title, 'Makna Santri');

    // Kitab 3 revisions (Sayyidul Istighfar & Istighfar is #20)
    expect(doc.flatEntries[19].section.id, 'sayyidul-istighfar-dan-istighfar');
    expect(doc.flatEntries[19].section.title, 'Sayyidul Istighfar dan Istighfar');
    final dzikir = doc.flatEntries[doc.indexOfSectionId('dzikir-pagi-petang')].section;
    expect((dzikir.raw['items'] as List).length, 14);

    // Kitab 4 revision (Hizbus Sakran 3x أَلْفِ)
    final ijazah = doc.flatEntries[doc.indexOfSectionId('ijazah-khusus-awrad')].section;
    final hizbusSakran = ((ijazah.raw['items'] as List)[1] as Map)['arabic'].toString();
    expect(
      'بِمِائَةِ أَلْفِ أَلْفِ أَلْفِ لَا حَوْلَ'.allMatches(hizbusSakran).length,
      4,
    );

    // Hizbun Nashr highlights & tasbih target
    final hn = doc.flatEntries[doc.indexOfSectionId('hizbun-nashr')].section;
    final hnItems = (hn.raw['items'] as List).cast<Map>();
    expect((hnItems[1]['highlights'] as List).isNotEmpty, isTrue);
    expect((hnItems[5]['highlights'] as List).length, 2);
    expect(hnItems[5]['tasbih_target'], 7);
  });

  testWidgets('Navigates from DailyPracticesScreen to SirrunNajahScreen and filters TOC', (tester) async {
    await tester.runAsync(() => SirrunNajahRepository.load());

    await tester.pumpWidget(
      const MaterialApp(
        home: DailyPracticesScreen(),
      ),
    );

    await tester.tap(find.text('Sirrun Najah Wa Salamah'));
    await tester.pumpAndSettle();

    expect(find.byType(SirrunNajahScreen), findsOneWidget);
    expect(find.text('Daftar Isi Kitab'), findsOneWidget);
    expect(find.text('29 Bagian'), findsOneWidget);

    // Filter menggunakan pencarian
    await tester.enterText(find.byType(TextField), 'Hizbun Nashr');
    await tester.pump();

    expect(find.text('Hizbun Nashr'), findsWidgets);
  });

  testWidgets('SirrunNajahReaderScreen renders all 29 sections and supports TOC jump & next navigation', (tester) async {
    final doc = (await tester.runAsync(() => SirrunNajahRepository.load()))!;

    await tester.pumpWidget(
      MaterialApp(
        home: SirrunNajahReaderScreen(
          document: doc,
          initialGlobalIndex: 0,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Uji perpindahan ke seluruh 29 bagian lewat tombol Berikutnya
    for (var i = 0; i < doc.flatEntries.length; i++) {
      expect(find.text('${i + 1} / ${doc.flatEntries.length}'), findsOneWidget);
      expect(tester.takeException(), isNull);
      if (i < doc.flatEntries.length - 1) {
        await tester.tap(find.text('Berikutnya'));
        await tester.pump();
      }
    }

    // Uji buka Daftar Isi Cepat dan lompat ke bagian Hizbun Nashr
    await tester.tap(find.byIcon(Icons.toc_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Daftar Isi Cepat'), findsOneWidget);
    final listScrollable = find.byType(Scrollable).last;
    final hizbunNashrFinder = find.text('Hizbun Nashr');
    await tester.scrollUntilVisible(
      hizbunNashrFinder,
      250,
      scrollable: listScrollable,
    );
    await tester.ensureVisible(hizbunNashrFinder.last);
    await tester.pumpAndSettle();
    await tester.tap(hizbunNashrFinder.last);
    await tester.pumpAndSettle();

    expect(find.text('Daftar Isi Cepat'), findsNothing);
    expect(find.text('Hizbun Nashr'), findsWidgets);
    // Scroll ke Bagian 4 (Baca 3x) dan pastikan tasbih counter tampil
    final tasbihFinder = find.text('+1 Baca');
    await tester.scrollUntilVisible(
      tasbihFinder,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tasbihFinder, findsWidgets);
    // Uji scroll ke Bagian 6 (حٰم 7x) dan ketuk +1 Baca
    await tester.ensureVisible(tasbihFinder.first);
    await tester.pumpAndSettle();
    await tester.tap(tasbihFinder.first);
    await tester.pump();
    expect(find.text('Hitungan Tasbih: 1 / 3'), findsOneWidget);
  });
}
