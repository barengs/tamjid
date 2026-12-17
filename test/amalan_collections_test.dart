import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tamjid/models/amalan_collection_model.dart';
import 'package:tamjid/models/parent_prayers_model.dart';
import 'package:tamjid/models/sirrun_najah_model.dart';
import 'package:tamjid/screens/amalan/amalan_collection_screen.dart';
import 'package:tamjid/screens/amalan/daily_practices_screen.dart';
import 'package:tamjid/screens/amalan/parent_prayers_screen.dart';
import 'package:tamjid/screens/amalan/sirrun_najah_reader_screen.dart';
import 'package:tamjid/widgets/quran_number_badge.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('AmalanCollectionRepository loads all 5 JSON datasets cleanly', () async {
    AmalanCollectionRepository.clearCache();

    final doaHarian = await AmalanCollectionRepository.load(
      'assets/data/doa_sehari_hari.json',
    );
    final dzikir = await AmalanCollectionRepository.load(
      'assets/data/dzikir_pagi_petang.json',
    );
    final wiridShalat = await AmalanCollectionRepository.load(
      'assets/data/wirid_setelah_shalat.json',
    );
    final shalawat = await AmalanCollectionRepository.load(
      'assets/data/shalawat_dan_tawasul.json',
    );
    final tahlil = await AmalanCollectionRepository.load(
      'assets/data/tahlil_dan_doa_arwah.json',
    );

    expect(doaHarian.categories.length, 4);
    expect(doaHarian.totalItems, 16);

    expect(dzikir.categories.length, 2);
    expect(dzikir.totalItems, 20);
    expect(dzikir.allItems.every((e) => e.fromSirrunNajah), isTrue);

    expect(wiridShalat.categories.length, 2);
    expect(wiridShalat.totalItems, 15);
    expect(wiridShalat.hasSirrunNajahSource, isTrue);

    expect(shalawat.categories.length, 2);
    expect(shalawat.totalItems, 14);
    expect(shalawat.hasSirrunNajahSource, isTrue);

    expect(tahlil.categories.length, 3);
    expect(tahlil.totalItems, 20);
    expect(tahlil.hasSirrunNajahSource, isTrue);
  });

  testWidgets('DailyPracticesScreen navigates to all 5 new AmalanCollectionScreen menus', (tester) async {
    await tester.runAsync(() async {
      await AmalanCollectionRepository.load('assets/data/doa_sehari_hari.json');
      await AmalanCollectionRepository.load('assets/data/dzikir_pagi_petang.json');
      await AmalanCollectionRepository.load('assets/data/wirid_setelah_shalat.json');
      await AmalanCollectionRepository.load('assets/data/shalawat_dan_tawasul.json');
      await AmalanCollectionRepository.load('assets/data/tahlil_dan_doa_arwah.json');
    });

    final menus = [
      'Doa Sehari-hari',
      'Dzikir Pagi & Petang',
      'Wirid Setelah Shalat',
      'Shalawat & Tawasul',
      'Tahlil & Doa Arwah',
    ];

    for (final menuTitle in menus) {
      await tester.pumpWidget(
        MaterialApp(key: UniqueKey(), home: const DailyPracticesScreen()),
      );

      final itemFinder = find.text(menuTitle);
      await tester.scrollUntilVisible(
        itemFinder,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(itemFinder);
      await tester.pumpAndSettle();
      await tester.tap(itemFinder);
      await tester.pumpAndSettle();

      expect(find.byType(AmalanCollectionScreen), findsOneWidget);
      expect(find.byType(QuranNumberBadge), findsWidgets);
      expect(find.text('Daftar Bacaan'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('AmalanCollectionScreen show/hide toggles Latin & Terjemah and counter works', (tester) async {
    await tester.runAsync(
      () => AmalanCollectionRepository.load('assets/data/dzikir_pagi_petang.json'),
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: AmalanCollectionScreen(
          assetPath: 'assets/data/dzikir_pagi_petang.json',
          screenTitle: 'Dzikir Pagi & Petang',
          prefPrefix: 'test_dzikir',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bismillaahir-rahmaanir-rahiim.'), findsOneWidget);
    expect(
      find.text('Dengan nama Allah Yang Maha Pengasih lagi Maha Penyayang.'),
      findsOneWidget,
    );

    final amalanArabicTexts = tester.widgetList<SelectableText>(
      find.byType(SelectableText),
    );
    expect(
      amalanArabicTexts.isNotEmpty &&
          amalanArabicTexts.every((st) => st.style?.fontFamily == 'AmiriQuran'),
      isTrue,
    );

    // Sembunyikan versi Latin via tombol pill
    await tester.tap(find.text('Latin'));
    await tester.pump();
    expect(find.text('Bismillaahir-rahmaanir-rahiim.'), findsNothing);

    // Sembunyikan Terjemah via ikon AppBar
    await tester.tap(find.byIcon(Icons.visibility_rounded).first);
    await tester.pump();
    expect(
      find.text('Dengan nama Allah Yang Maha Pengasih lagi Maha Penyayang.'),
      findsNothing,
    );

    // Tampilkan kembali keduanya
    await tester.tap(find.text('Latin'));
    await tester.tap(find.text('Terjemah'));
    await tester.pump();
    expect(find.text('Bismillaahir-rahmaanir-rahiim.'), findsOneWidget);
    expect(
      find.text('Dengan nama Allah Yang Maha Pengasih lagi Maha Penyayang.'),
      findsOneWidget,
    );

    // Uji penghitung dzikir +1 Baca pada item ke-2 (3x)
    final counterFinder = find.text('Hitungan Bacaan: 0 / 3');
    await tester.scrollUntilVisible(
      counterFinder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(counterFinder, findsOneWidget);
    final plusOneFinder = find.text('+1 Baca').first;
    await tester.ensureVisible(plusOneFinder);
    await tester.pumpAndSettle();
    await tester.tap(plusOneFinder);
    await tester.pump();
    expect(find.text('Hitungan Bacaan: 1 / 3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ParentPrayersScreen & SirrunNajahReaderScreen show/hide icons toggle Latin/Terjemah/Pegon', (tester) async {
    await tester.runAsync(() => ParentPrayersRepository.load());
    final snDoc = (await tester.runAsync(() => SirrunNajahRepository.load()))!;

    // 1. Uji ParentPrayersScreen show/hide Latin & Terjemah
    await tester.pumpWidget(const MaterialApp(home: ParentPrayersScreen()));
    await tester.pumpAndSettle();

    expect(find.byType(QuranNumberBadge), findsWidgets);
    expect(find.text('Latin'), findsOneWidget);
    expect(find.text('Terjemah'), findsOneWidget);

    final parentArabicTexts = tester.widgetList<SelectableText>(
      find.byType(SelectableText),
    );
    expect(
      parentArabicTexts.isNotEmpty &&
          parentArabicTexts.every((st) => st.style?.fontFamily == 'AmiriQuran'),
      isTrue,
    );

    await tester.tap(find.text('Latin'));
    await tester.pump();
    expect(find.byIcon(Icons.visibility_off_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.visibility_rounded).first);
    await tester.pump();
    expect(find.byIcon(Icons.visibility_off_rounded), findsWidgets);

    // 2. Uji SirrunNajahReaderScreen show/hide Terjemah & Pegon
    await tester.pumpWidget(
      MaterialApp(
        home: SirrunNajahReaderScreen(
          document: snDoc,
          initialGlobalIndex: 0, // kaifiyah-yasin (memiliki Pegon + Indonesia)
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(QuranNumberBadge), findsWidgets);
    expect(find.text('Terjemah'), findsOneWidget);
    expect(find.text('Pegon'), findsOneWidget);

    final snArabicTexts = tester.widgetList<SelectableText>(
      find.byType(SelectableText),
    );
    expect(
      snArabicTexts.isNotEmpty &&
          snArabicTexts.every((st) => st.style?.fontFamily == 'AmiriQuran'),
      isTrue,
    );

    await tester.tap(find.text('Pegon'));
    await tester.pump();
    expect(find.byIcon(Icons.visibility_off_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
