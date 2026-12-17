import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:tamjid/screens/splash_screen.dart';

void main() {
  testWidgets('SplashScreen displays full calligraphic Assalamualaikum greeting without overflow on narrow screens', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: SplashScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('السَّلَامُ عَلَيْكُمْ وَرَحْمَةُ اللَّهِ وَبَرَكَاتُهُ'),
      findsOneWidget,
    );
    expect(
      find.text('Assalamu\'alaikum Warahmatullahi Wabarakatuh'),
      findsOneWidget,
    );

    final arabicText = tester.widget<Text>(
      find.text('السَّلَامُ عَلَيْكُمْ وَرَحْمَةُ اللَّهِ وَبَرَكَاتُهُ'),
    );
    expect(arabicText.style?.fontFamily, 'ArefRuqaa');
    expect(tester.takeException(), isNull);
  });
}
