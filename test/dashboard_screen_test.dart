import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vanthenda_paalkaran/core/widgets/app_bottom_navigation.dart';
import 'package:vanthenda_paalkaran/features/manager_portal/presentation/providers/dashboard_provider.dart';
import 'package:vanthenda_paalkaran/features/manager_portal/presentation/screens/dashboard/dashboard_screen.dart';
import 'package:vanthenda_paalkaran/features/vendor_portal/data/repositories/delivery_repository.dart';

Widget _buildTestApp({
  required Map<String, dynamic> stats,
  required List<DeliveryModel> deliveries,
  Map<String, String> customerNames = const {},
  double textScale = 1.0,
}) {
  return ProviderScope(
    overrides: [
      dashboardStatsProvider.overrideWith((ref) async => stats),
      todaysDeliveriesProvider.overrideWith((ref) async => deliveries),
      dashboardCustomerNamesProvider.overrideWith((ref) async => customerNames),
      dashboardMilkTypeNamesProvider.overrideWithValue(const {
        'mt-1': 'Pure Cow Milk',
        'mt-2': 'Pure Buffalo Milk',
      }),
    ],
    child: MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
      home: Scaffold(
        extendBody: false,
        body: const DashboardScreen(),
        bottomNavigationBar: AppBottomNavigation(
          currentIndex: 0,
          onDestinationSelected: (_) {},
        ),
      ),
    ),
  );
}

List<DeliveryModel> _sampleDeliveries() {
  final now = DateTime.now();
  return [
    DeliveryModel(
      id: 'd-1',
      vendorId: 'v-1',
      customerId: 'c-1',
      milkTypeId: 'mt-1',
      deliveryDate: now,
      session: 'morning',
      quantity: 1.5,
      pricePerLiter: 50,
      totalAmount: 75,
      isDelivered: true,
      isExtraMilk: false,
      routeSequence: 1,
      deliveredAt: now,
    ),
    DeliveryModel(
      id: 'd-2',
      vendorId: 'v-1',
      customerId: 'c-2',
      milkTypeId: 'mt-2',
      deliveryDate: now,
      session: 'morning',
      quantity: 2.0,
      pricePerLiter: 65,
      totalAmount: 130,
      isDelivered: false,
      isExtraMilk: false,
      routeSequence: 2,
    ),
  ];
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('DashboardScreen responsive widths', () {
    const widths = <double>[320, 360, 390, 412, 480, 600, 800];

    for (final width in widths) {
      testWidgets('renders without overflow at ${width.toInt()}px', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          _buildTestApp(
            stats: const {
              'morningLiters': 45.0,
              'morningTarget': 120.0,
              'revenueToday': 125450.0,
              'pendingDeliveries': 99,
            },
            deliveries: _sampleDeliveries(),
            customerNames: const {
              'c-1':
                  'Sri Thiruvengadamoorthy Subramanian Chettiar Household',
              'c-2': 'Priya Sharma',
            },
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text("Today's overview"), findsOneWidget);
        expect(find.text("Today's Dispatch Target"), findsOneWidget);
        expect(find.text("Today's revenue"), findsOneWidget);
        expect(find.text('Pending routes'), findsOneWidget);
        expect(find.text('Recent Deliveries'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('renders without overflow at 320px with 1.3x text scale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        _buildTestApp(
          stats: const {
            'morningLiters': 45.0,
            'morningTarget': 120.0,
            'revenueToday': 125450.0,
            'pendingDeliveries': 14,
          },
          deliveries: _sampleDeliveries(),
          customerNames: const {
            'c-1': 'Sri Thiruvengadamoorthy Subramanian Chettiar',
            'c-2': 'Priya Sharma',
          },
          textScale: 1.3,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("Today's overview"), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('DashboardScreen states & edge cases', () {
    testWidgets('handles zero dispatch progress and empty deliveries', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        _buildTestApp(
          stats: const {
            'morningLiters': 0.0,
            'morningTarget': 120.0,
            'revenueToday': 0.0,
            'pendingDeliveries': 0,
          },
          deliveries: const [],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Not started'), findsOneWidget);
      expect(find.text('0%'), findsOneWidget);
      expect(find.text('0 L delivered'), findsOneWidget);
      expect(find.text('120 L remaining'), findsOneWidget);
      expect(find.text('No deliveries scheduled for today'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('handles completed dispatch target', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        _buildTestApp(
          stats: const {
            'morningLiters': 120.0,
            'morningTarget': 120.0,
            'revenueToday': 6000.0,
            'pendingDeliveries': 0,
          },
          deliveries: _sampleDeliveries(),
          customerNames: const {'c-1': 'Karthik R.', 'c-2': 'Priya S.'},
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Completed'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
      expect(find.text('0 L remaining'), findsOneWidget);
      expect(find.text('Karthik R.'), findsOneWidget);
      expect(find.text('Priya S.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
