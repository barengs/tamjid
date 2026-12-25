import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:tamjid/models/wali_user.dart';
import 'package:tamjid/providers/auth_provider.dart';
import 'package:tamjid/providers/finance_provider.dart';
import 'package:tamjid/providers/kesantrian_provider.dart';
import 'package:tamjid/providers/student_provider.dart';
import 'package:tamjid/screens/profile/profile_screen.dart';

class _FakeAuthProvider extends AuthProvider {
  final WaliUser? mockUser;
  String? deleteResult;
  String? lastPassword;
  String? lastReason;

  _FakeAuthProvider({this.mockUser, this.deleteResult});

  @override
  WaliUser? get currentUser => mockUser;

  @override
  Future<String?> deleteAccount({
    required String password,
    String? reason,
  }) async {
    lastPassword = password;
    lastReason = reason;
    return deleteResult;
  }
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

  Widget buildSubject(_FakeAuthProvider auth, VoidCallback onLogout) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ChangeNotifierProvider(create: (_) => StudentProvider()),
        ChangeNotifierProvider(create: (_) => FinanceProvider()),
        ChangeNotifierProvider(create: (_) => KesantrianProvider()),
      ],
      child: MaterialApp(
        home: ProfileScreen(onLogout: onLogout),
      ),
    );
  }

  testWidgets('ProfileScreen displays Hapus Akun menu and validates confirmation dialog', (tester) async {
    final auth = _FakeAuthProvider(mockUser: testUser, deleteResult: 'Password tidak sesuai.');
    var logoutCalled = false;

    await tester.pumpWidget(buildSubject(auth, () => logoutCalled = true));
    await tester.pumpAndSettle();

    final deleteMenu = find.text('Hapus Akun');
    await tester.scrollUntilVisible(
      deleteMenu,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(deleteMenu);
    await tester.pumpAndSettle();
    expect(deleteMenu, findsOneWidget);

    await tester.tap(deleteMenu);
    await tester.pumpAndSettle();

    expect(find.text('Hapus Akun?'), findsOneWidget);
    final confirmBtn = find.widgetWithText(ElevatedButton, 'Hapus Akun');
    expect(tester.widget<ElevatedButton>(confirmBtn).onPressed, isNull);

    // Isi password saja -> tombol masih disabled sampai checkbox dicentang
    await tester.enterText(find.byType(TextField).first, 'wrong123');
    await tester.pump();
    expect(tester.widget<ElevatedButton>(confirmBtn).onPressed, isNull);

    // Centang konfirmasi -> tombol aktif
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    expect(tester.widget<ElevatedButton>(confirmBtn).onPressed, isNotNull);

    // Submit -> tampil pesan error inline dan onLogout tidak dipanggil
    await tester.tap(confirmBtn);
    await tester.pumpAndSettle();
    expect(find.text('Password tidak sesuai.'), findsOneWidget);
    expect(logoutCalled, isFalse);
  });

  testWidgets('Confirming delete account invokes deleteAccount and triggers onLogout on success', (tester) async {
    final auth = _FakeAuthProvider(mockUser: testUser, deleteResult: null);
    var logoutCalled = false;

    await tester.pumpWidget(buildSubject(auth, () => logoutCalled = true));
    await tester.pumpAndSettle();

    final deleteMenu = find.text('Hapus Akun');
    await tester.scrollUntilVisible(
      deleteMenu,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(deleteMenu);
    await tester.pumpAndSettle();
    await tester.tap(deleteMenu);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'secret123');
    await tester.enterText(find.byType(TextField).at(1), 'Sudah tidak dipakai');
    await tester.tap(find.byType(Checkbox));
    await tester.pump();

    await tester.tap(find.widgetWithText(ElevatedButton, 'Hapus Akun'));
    await tester.pumpAndSettle();

    expect(auth.lastPassword, 'secret123');
    expect(auth.lastReason, 'Sudah tidak dipakai');
    expect(logoutCalled, isTrue);
    expect(find.text('Akun Anda berhasil dihapus.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
