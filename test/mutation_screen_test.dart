import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:tamjid/models/finance.dart';
import 'package:tamjid/models/santri.dart';
import 'package:tamjid/providers/finance_provider.dart';
import 'package:tamjid/screens/finance/mutation_screen.dart';

class MockFinanceProvider extends FinanceProvider {
  final List<AccountMovementItem> mockMovements;
  DateTime? lastStartDate;
  DateTime? lastEndDate;
  int fetchCount = 0;

  MockFinanceProvider(this.mockMovements);

  @override
  bool get isLoadingMovements => false;

  @override
  List<AccountMovementItem> get movements => mockMovements;

  @override
  Future<bool> fetchMovements(
    String nis, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    fetchCount++;
    lastStartDate = startDate;
    lastEndDate = endDate;
    return true;
  }
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  final student = Student(
    id: 1,
    nis: '14400197052',
    firstName: 'Moh. Kholilur',
    lastName: 'Rohman',
    status: 'active',
  );

  final fixedNow = DateTime(2026, 10, 4, 12, 0);

  final testItems = [
    const AccountMovementItem(
      id: 1,
      accountNumber: '14400197052',
      type: 'debit',
      amount: 200000,
      balanceBefore: 300000,
      balanceAfter: 100000,
      description: 'Pembayaran UCS ( Unit Catering Santri ) [PAY-20261004-WCEPEAWF]',
      createdAt: '2026-10-04T03:00:00Z', // Hari ini
    ),
    const AccountMovementItem(
      id: 2,
      accountNumber: '14400197052',
      type: 'credit',
      amount: 150000,
      balanceBefore: 0,
      balanceAfter: 150000,
      description: 'Top-up tunai via kasir',
      createdAt: '2026-10-02T02:00:00Z', // 2 hari lalu (masuk 3 hari & 7 hari)
    ),
    const AccountMovementItem(
      id: 3,
      accountNumber: '14400197052',
      type: 'debit',
      amount: 15000,
      balanceBefore: 150000,
      balanceAfter: 135000,
      description: 'Belanja Koperasi 5 hari lalu',
      createdAt: '2026-09-29T05:00:00Z', // 5 hari lalu (masuk 7 hari saja)
    ),
    const AccountMovementItem(
      id: 4,
      accountNumber: '14400197052',
      type: 'credit',
      amount: 500000,
      balanceBefore: 0,
      balanceAfter: 500000,
      description: 'Transaksi Lama 10 Hari Lalu',
      createdAt: '2026-09-24T05:00:00Z', // 10 hari lalu (harus disembunyikan!)
    ),
  ];

  testWidgets('MutationScreen renders without RenderFlex overflow on narrow screen and excludes >7 days', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final mockFinance = MockFinanceProvider(testItems);

    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider<FinanceProvider>.value(
          value: mockFinance,
          child: MutationScreen(student: student, initialNow: fixedNow),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Riwayat Mutasi'), findsOneWidget);
    expect(find.text('Rentang Tanggal'), findsOneWidget);
    expect(find.text('7 Hari Terakhir'), findsOneWidget);
    expect(find.text('Riwayat mutasi hanya ditampilkan untuk 7 hari terakhir.'), findsOneWidget);

    // Transaksi dalam 7 hari terakhir tampil
    expect(find.text('Pembayaran UCS ( Unit Catering Santri ) [PAY-20261004-WCEPEAWF]'), findsOneWidget);
    expect(find.text('Top-up tunai via kasir'), findsOneWidget);
    expect(find.text('Belanja Koperasi 5 hari lalu'), findsOneWidget);
    // Transaksi > 7 hari disembunyikan secara ketat
    expect(find.text('Transaksi Lama 10 Hari Lalu'), findsNothing);

    expect(find.text('- Rp 200.000'), findsOneWidget);
    expect(find.text('+ Rp 150.000'), findsOneWidget);

    // Memastikan parameter tanggal 7 hari dikirim ke fetchMovements
    expect(mockFinance.lastStartDate, DateTime(2026, 9, 28));
    expect(mockFinance.lastEndDate, DateTime(2026, 10, 4));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Preset chips filter displayed movements and update fetchMovements date range', (tester) async {
    final mockFinance = MockFinanceProvider(testItems);

    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider<FinanceProvider>.value(
          value: mockFinance,
          child: MutationScreen(student: student, initialNow: fixedNow),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Pilih preset "Hari Ini"
    await tester.tap(find.text('Hari Ini'));
    await tester.pumpAndSettle();
    expect(mockFinance.lastStartDate, DateTime(2026, 10, 4));
    expect(mockFinance.lastEndDate, DateTime(2026, 10, 4));
    expect(find.text('Pembayaran UCS ( Unit Catering Santri ) [PAY-20261004-WCEPEAWF]'), findsOneWidget);
    expect(find.text('Top-up tunai via kasir'), findsNothing);
    expect(find.text('Belanja Koperasi 5 hari lalu'), findsNothing);

    // Pilih preset "3 Hari Terakhir"
    await tester.tap(find.text('3 Hari Terakhir'));
    await tester.pumpAndSettle();
    expect(mockFinance.lastStartDate, DateTime(2026, 10, 2));
    expect(mockFinance.lastEndDate, DateTime(2026, 10, 4));
    expect(find.text('Top-up tunai via kasir'), findsOneWidget);
    expect(find.text('Belanja Koperasi 5 hari lalu'), findsNothing);
  });

  testWidgets('Tapping Pilih Tanggal opens DateRangePickerDialog capped to 7 days', (tester) async {
    final mockFinance = MockFinanceProvider(testItems);

    await tester.pumpWidget(
      MaterialApp(
        home: ChangeNotifierProvider<FinanceProvider>.value(
          value: mockFinance,
          child: MutationScreen(student: student, initialNow: fixedNow),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pilih Tanggal'));
    await tester.pumpAndSettle();

    expect(find.byType(DateRangePickerDialog), findsOneWidget);
    expect(find.text('Pilih Rentang (Maks. 7 Hari Terakhir)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
