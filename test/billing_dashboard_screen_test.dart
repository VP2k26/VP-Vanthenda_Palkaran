import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vanthenda_paalkaran/features/manager_portal/data/repositories/billing_repository.dart';
import 'package:vanthenda_paalkaran/features/manager_portal/presentation/screens/billing/billing_dashboard_screen.dart';

class _FakeBillingRepository extends BillingRepository {
  final List<BillModel> _bills;

  _FakeBillingRepository(this._bills);

  @override
  Future<List<BillModel>> fetchMonthlyBills() async => List.of(_bills);

  @override
  Future<double> getPendingAmount() async {
    double total = 0;
    for (final b in _bills) {
      if (!b.isPaid) total += b.amountDue;
    }
    return total;
  }

  @override
  Future<void> generateMonthlyBills() async {}

  @override
  Future<void> recordPayment({
    required String billId,
    required double amount,
    required String paymentMethod,
  }) async {
    final idx = _bills.indexWhere((b) => b.id == billId);
    if (idx != -1) {
      final b = _bills[idx];
      _bills[idx] = b.copyWith(
        isPaid: true,
        amountPaid: b.totalAmount,
        amountDue: 0,
        paidAt: DateTime.now(),
      );
    }
  }
}

List<BillModel> _sampleBills() {
  final now = DateTime.now();
  return [
    BillModel(
      id: 'b-1',
      vendorId: 'v-1',
      customerId: 'c-1',
      customerName:
          'Sri Thiruvengadamoorthy Subramanian Chettiar Dairy Household',
      billingMonth: now.month,
      billingYear: now.year,
      totalLiters: 120.5,
      totalAmount: 125450,
      amountPaid: 0,
      amountDue: 125450,
      isPaid: false,
    ),
    BillModel(
      id: 'b-2',
      vendorId: 'v-1',
      customerId: 'c-2',
      customerName: 'Priya Sharma',
      billingMonth: now.month,
      billingYear: now.year,
      totalLiters: 45.0,
      totalAmount: 2250,
      amountPaid: 1000,
      amountDue: 1250,
      isPaid: false,
    ),
    BillModel(
      id: 'b-3',
      vendorId: 'v-1',
      customerId: 'c-3',
      customerName: 'Ramesh Kumar',
      billingMonth: now.month,
      billingYear: now.year,
      totalLiters: 30.0,
      totalAmount: 1500,
      amountPaid: 1500,
      amountDue: 0,
      isPaid: true,
    ),
  ];
}

Widget _buildTestApp(
  BillingRepository repo, {
  double textScale = 1.0,
}) {
  return ProviderScope(
    overrides: [
      billingRepositoryProvider.overrideWithValue(repo),
    ],
    child: MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
      home: const BillingDashboardScreen(),
    ),
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('BillingDashboardScreen responsive widths', () {
    const widths = <double>[320, 360, 390, 412, 480, 600, 800];

    for (final width in widths) {
      testWidgets('renders without overflow at ${width.toInt()}px', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final repo = _FakeBillingRepository(_sampleBills());
        await tester.pumpWidget(_buildTestApp(repo));
        await tester.pumpAndSettle();

        expect(find.text('Billing'), findsOneWidget);
        expect(find.text('Pending Collection'), findsOneWidget);
        expect(find.text('Total Billed'), findsOneWidget);
        expect(find.text('Collected'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('renders without overflow at 320px with 1.3x text scale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final repo = _FakeBillingRepository(_sampleBills());
      await tester.pumpWidget(_buildTestApp(repo, textScale: 1.3));
      await tester.pumpAndSettle();

      expect(find.text('Billing'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('BillingDashboardScreen states & filters', () {
    testWidgets(
      'displays Pending, Partially Paid, Fully Paid statuses and conditional Collect Payment',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final repo = _FakeBillingRepository(_sampleBills());
        await tester.pumpWidget(_buildTestApp(repo));
        await tester.pumpAndSettle();

        expect(find.text('Pending'), findsOneWidget);
        expect(find.text('Partially Paid'), findsOneWidget);
        expect(find.text('Collect Payment'), findsNWidgets(2));

        await tester.scrollUntilVisible(
          find.text('Fully Paid'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Fully Paid'), findsOneWidget);
      },
    );

    testWidgets('search, status filters, and month selector work', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final repo = _FakeBillingRepository(_sampleBills());
      await tester.pumpWidget(_buildTestApp(repo));
      await tester.pumpAndSettle();

      // Filter by Paid
      await tester.tap(find.text('Paid (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Ramesh Kumar'), findsOneWidget);
      expect(find.text('Priya Sharma'), findsNothing);
      expect(find.text('Collect Payment'), findsNothing);

      // Filter by Pending
      await tester.tap(find.text('Pending (2)'));
      await tester.pumpAndSettle();
      expect(find.text('Priya Sharma'), findsOneWidget);
      expect(find.text('Ramesh Kumar'), findsNothing);

      // Search by customer name
      await tester.enterText(find.byType(TextField), 'Priya');
      await tester.pumpAndSettle();
      expect(find.text('Priya Sharma'), findsOneWidget);
      expect(find.text('Collect Payment'), findsOneWidget);

      // Switch to previous month -> empty state
      await tester.tap(find.byIcon(Icons.chevron_left_rounded));
      await tester.pumpAndSettle();
      expect(find.textContaining('No bills for'), findsOneWidget);
    });

    testWidgets('empty state renders cleanly', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final repo = _FakeBillingRepository([]);
      await tester.pumpWidget(_buildTestApp(repo));
      await tester.pumpAndSettle();

      expect(find.textContaining('No bills for'), findsOneWidget);
      expect(find.text('Generate Bills'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
