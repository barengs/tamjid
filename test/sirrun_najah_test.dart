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

  test('SirrunNajahRepository loads 4 books and 28 sections from asset', () async {
    SirrunNajahRepository.clearCache();
    final doc = await SirrunNajahRepository.load();

    expect(doc.metadata.title, 'Sirrun Najah Wa Salamah');
    expect(doc.metadata.totalPages, 206);
    expect(doc.books.length, 4);
    expect(doc.flatEntries.length, 28);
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
    expect(find.text('28 Bagian'), findsOneWidget);

    // Filter menggunakan pencarian
    await tester.enterText(find.byType(TextField), 'Hizbun Nashr');
    await tester.pump();

    expect(find.text('Hizbun Nashr'), findsWidgets);
  });

  testWidgets('SirrunNajahReaderScreen renders all 28 sections and supports TOC jump & next navigation', (tester) async {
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

    // Uji perpindahan ke seluruh 28 bagian lewat tombol Berikutnya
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
  });
}
