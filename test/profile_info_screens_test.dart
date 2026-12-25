import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tamjid/models/wali_user.dart';
import 'package:tamjid/providers/auth_provider.dart';
import 'package:tamjid/providers/finance_provider.dart';
import 'package:tamjid/providers/kesantrian_provider.dart';
import 'package:tamjid/providers/student_provider.dart';
import 'package:tamjid/screens/profile/faq_screen.dart';
import 'package:tamjid/screens/profile/profile_screen.dart';
import 'package:tamjid/screens/profile/terms_screen.dart';

class _FakeAuthProvider extends AuthProvider {
  final WaliUser? mockUser;
  _FakeAuthProvider({this.mockUser});

  @override
  WaliUser? get currentUser => mockUser;
}

void main() {
  final testUser = WaliUser(
    id: 10,
    name: 'Ahmad Dahlan',
    email: 'ahmad@example.com',
    username: '3528012345670001',
    profile: ParentProfile(
      id: 5,
      userId: 10,
      firstName: 'Ahmad',
      lastName: 'Dahlan',
      nik: '3528012345670001',
      kk: '3528012345670001',
      email: 'ahmad@example.com',
      phone: '081234567890',
      parentAs: 'ayah',
      gender: 'L',
    ),
  );

  Widget buildProfile() {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(
          value: _FakeAuthProvider(mockUser: testUser),
        ),
        ChangeNotifierProvider(create: (_) => StudentProvider()),
        ChangeNotifierProvider(create: (_) => FinanceProvider()),
        ChangeNotifierProvider(create: (_) => KesantrianProvider()),
      ],
      child: MaterialApp(
        home: ProfileScreen(onLogout: () {}),
      ),
    );
  }

  testWidgets('ProfileScreen navigates to FaqScreen and TermsScreen', (tester) async {
    await tester.pumpWidget(buildProfile());
    await tester.pumpAndSettle();

    final faqMenu = find.text('FAQ (Tanya Jawab)');
    await tester.scrollUntilVisible(
      faqMenu,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(faqMenu);
    await tester.pumpAndSettle();
    await tester.tap(faqMenu);
    await tester.pumpAndSettle();

    expect(find.byType(FaqScreen), findsOneWidget);
    expect(find.text('FAQ & Tanya Jawab'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    final termsMenu = find.text('Syarat & Ketentuan');
    await tester.ensureVisible(termsMenu);
    await tester.pumpAndSettle();
    await tester.tap(termsMenu);
    await tester.pumpAndSettle();

    expect(find.byType(TermsScreen), findsOneWidget);
    expect(find.text('Syarat & Ketentuan Penggunaan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('FaqScreen filters by category & search and expands answer', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: FaqScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ChoiceChip, 'Keuangan'));
    await tester.pumpAndSettle();

    final qFinder = find.text('Ke rekening mana transfer top-up & pembayaran dilakukan?');
    expect(qFinder, findsOneWidget);

    await tester.tap(qFinder);
    await tester.pumpAndSettle();
    expect(find.textContaining('7352581048'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'tidak-ada-kata-kunci-xyz');
    await tester.pumpAndSettle();
    expect(find.text('Pertanyaan tidak ditemukan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TermsScreen renders all numbered sections cleanly', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: TermsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Syarat & Ketentuan Penggunaan'), findsOneWidget);
    expect(find.text('Ketentuan Umum & Penerimaan'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Perubahan Ketentuan & Kontak Resmi'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Perubahan Ketentuan & Kontak Resmi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
