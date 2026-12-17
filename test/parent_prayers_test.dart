import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tamjid/models/parent_prayers_model.dart';
import 'package:tamjid/screens/amalan/daily_practices_screen.dart';
import 'package:tamjid/screens/amalan/parent_prayers_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('ParentPrayersRepository loads 4 categories and 15 prayers from asset', () async {
    ParentPrayersRepository.clearCache();
    final doc = await ParentPrayersRepository.load();

    expect(doc.metadata.title, 'Doa Orang Tua untuk Anak');
    expect(doc.categories.length, 4);
    expect(doc.totalPrayers, 15);
    expect(doc.tips.length, 4);
  });

  testWidgets('Navigates from DailyPracticesScreen to ParentPrayersScreen, filters, favorites, and opens focus reader via TOC', (tester) async {
    await tester.runAsync(() => ParentPrayersRepository.load());

    await tester.pumpWidget(
      const MaterialApp(
        home: DailyPracticesScreen(),
      ),
    );

    await tester.tap(find.text('Doa Orang Tua untuk Anak'));
    await tester.pumpAndSettle();

    expect(find.byType(ParentPrayersScreen), findsOneWidget);
    expect(find.text('Kumpulan Doa Pilihan'), findsOneWidget);
    expect(find.text('15 Doa'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Filter menggunakan pencarian
    await tester.enterText(find.byType(TextField), 'Ibnu Abbas'.toLowerCase());
    await tester.pump();
    // Cari "Paham Agama" yang cocok di judul doa #6
    await tester.enterText(find.byType(TextField), 'Paham Agama');
    await tester.pump();
    expect(find.text('Doa Anak Paham Agama & Ilmu Tafsir'), findsOneWidget);
    expect(find.text('2 Doa'), findsOneWidget);

    // Bersihkan pencarian
    await tester.tap(find.byIcon(Icons.clear_rounded));
    await tester.pump();
    expect(find.text('15 Doa'), findsOneWidget);

    // Toggle favorit pada doa pertama
    final firstFavIcon = find.byIcon(Icons.favorite_border_rounded).first;
    await tester.ensureVisible(firstFavIcon);
    await tester.pumpAndSettle();
    await tester.tap(firstFavIcon);
    await tester.pump();
    expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Favorit (1)'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Favorit (1)'), findsOneWidget);

    // Buka Daftar Isi Cepat & lompat ke Mode Fokus baca
    await tester.tap(find.byIcon(Icons.toc_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Daftar Isi Doa'), findsOneWidget);

    await tester.tap(
      find.text('Doa Anak Menjadi Penyejuk Hati (Qurrata A\'yun)').last,
    );
    await tester.pumpAndSettle();

    expect(find.text('Doa 1 / 15'), findsOneWidget);
    await tester.tap(find.text('Berikutnya'));
    await tester.pumpAndSettle();
    expect(find.text('Doa 2 / 15'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
