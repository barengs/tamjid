import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tamjid/models/majmu_model.dart';
import 'package:tamjid/screens/majmu/majmu_reader_screen.dart';
import 'package:tamjid/screens/majmu/majmu_screen.dart';
import 'package:tamjid/widgets/quran_number_badge.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('MajmuRepository loads 11 Majmu surahs and 37 Juz 30 surahs (48 total)', () async {
    MajmuRepository.clearCache();
    final doc = await MajmuRepository.load();

    expect(doc.categories.length, 2);
    expect(doc.categories[0].id, 'surah-majmu');
    expect(doc.categories[0].surahs.length, 11);
    expect(doc.categories[1].id, 'juz-30');
    expect(doc.categories[1].surahs.length, 37);
    expect(doc.totalSurahs, 48);

    final yasin = doc.allSurahs.firstWhere((s) => s.surahNumber == 36);
    expect(yasin.ayahs.length, 83);
    final kahfi = doc.allSurahs.firstWhere((s) => s.surahNumber == 18);
    expect(kahfi.ayahs.length, 110);
    final anNaba = doc.allSurahs.firstWhere((s) => s.surahNumber == 78);
    expect(anNaba.ayahs.length, 40);
  });

  testWidgets('MajmuReaderScreen renders continuous digital mushaf without latin or translation', (tester) async {
    final doc = await tester.runAsync(() => MajmuRepository.load());
    final yasin = doc!.allSurahs.firstWhere((s) => s.surahNumber == 36);

    await tester.pumpWidget(const MaterialApp(home: MajmuScreen()));
    await tester.pumpAndSettle();

    expect(find.byType(QuranNumberBadge), findsWidgets);
    expect(find.text('Semua (48)'), findsOneWidget);
    expect(find.text("Surah Majmu' (11)"), findsOneWidget);
    expect(find.text('Juz 30 (37)'), findsOneWidget);

    // Filter kategori Juz 30
    await tester.tap(find.text('Juz 30 (37)'));
    await tester.pump();
    expect(find.text("An-Naba'"), findsOneWidget);

    // Kembali ke Semua & cari Yasin
    await tester.tap(find.text('Semua (48)'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Yasin');
    await tester.pump();
    expect(find.text('Yasin'), findsWidgets);

    // Buka Surat Yasin
    await tester.tap(find.text('Yasin').last);
    await tester.pumpAndSettle();

    expect(find.byType(MajmuReaderScreen), findsOneWidget);
    expect(find.text('QS. 36 • 83 Ayat • Makkiyah'), findsOneWidget);

    // Pastikan tidak ada toggle maupun teks Latin dan Terjemahan
    expect(find.text('Latin'), findsNothing);
    expect(find.text('Terjemah'), findsNothing);
    expect(find.byIcon(Icons.visibility_rounded), findsNothing);
    expect(find.byIcon(Icons.visibility_off_rounded), findsNothing);
    expect(find.textContaining(yasin.ayahs.first.latin), findsNothing);
    expect(find.textContaining(yasin.ayahs.first.translation), findsNothing);

    // Pastikan ayat dirender bersambung dalam satu RichText (Text.rich) dengan font AmiriQuran dan dipisah nomor ayat badge Arab
    final richTexts = tester.widgetList<RichText>(find.byType(RichText));
    final hasContinuousYasin = richTexts.any((rt) {
      final plain = rt.text.toPlainText();
      return plain.contains(yasin.ayahs[0].arabic) &&
          plain.contains(yasin.ayahs[1].arabic) &&
          rt.text.style?.fontFamily == 'AmiriQuran';
    });
    expect(hasContinuousYasin, isTrue);
    expect(find.text('١'), findsOneWidget);
    expect(find.text('٢'), findsOneWidget);

    // Pastikan Pengaturan Tampilan hanya berisi Ukuran Huruf Arab tanpa switch Latin/Terjemahan
    await tester.tap(find.byIcon(Icons.text_fields_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Ukuran Huruf Arab'), findsOneWidget);
    expect(find.text('Tampilkan Versi Latin'), findsNothing);
    expect(find.text('Tampilkan Terjemahan'), findsNothing);

    // Tutup sheet pengaturan tampilan sebelum navigasi berikutnya
    Navigator.of(tester.element(find.text('Ukuran Huruf Arab'))).pop();
    await tester.pumpAndSettle();

    // Uji tombol Berikutnya pindah ke surah berikutnya (Ad-Dukhan)
    await tester.tap(find.text('Berikutnya'));
    await tester.pumpAndSettle();
    expect(find.text('QS. 44 • 59 Ayat • Makkiyah'), findsOneWidget);

    // Uji Daftar Surah Cepat
    await tester.tap(find.byIcon(Icons.toc_rounded));
    await tester.pumpAndSettle();
    expect(find.text("Daftar Surah Majmu' & Juz 30"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
