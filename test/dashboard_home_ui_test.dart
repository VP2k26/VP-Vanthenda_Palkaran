import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vanthenda_paalkaran/core/widgets/app_bottom_navigation.dart';
import 'package:vanthenda_paalkaran/features/manager_portal/presentation/providers/dashboard_provider.dart';
import 'package:vanthenda_paalkaran/features/manager_portal/presentation/screens/dashboard/dashboard_screen.dart';
import 'package:vanthenda_paalkaran/features/vendor_portal/data/repositories/delivery_repository.dart';

void main() {
  final sampleDeliveries = [
    DeliveryModel(
      id: 'd1',
      vendorId: 'v1',
      customerId: 'c1',
      milkTypeId: 'm1',
      deliveryDate: DateTime(2026, 12, 15),
      session: 'morning',
      quantity: 1.5,
      pricePerLiter: 54.0,
      totalAmount: 81.0,
      isDelivered: true,
      isExtraMilk: false,
      deliveredAt: DateTime(2026, 12, 15, 6, 15),
      routeSequence: 1,
    ),
    DeliveryModel(
      id: 'd2',
      vendorId: 'v1',
      customerId: 'c2',
      milkTypeId: 'm1',
      deliveryDate: DateTime(2026, 12, 15),
      session: 'morning',
      quantity: 1.5,
      pricePerLiter: 54.0,
      totalAmount: 81.0,
      isDelivered: true,
      isExtraMilk: false,
      deliveredAt: DateTime(2026, 12, 15, 6, 22),
      routeSequence: 2,
    ),
  ];

  Widget buildTestDashboard({
    Key? scopeKey,
    double morningLiters = 45.0,
    double morningTarget = 120.0,
    double revenueToday = 75.0,
    int pendingDeliveries = 7,
    Map<String, String>? customerNames,
    double textScale = 1.0,
  }) {
    return ProviderScope(
      key: scopeKey,
      overrides: [
        dashboardStatsProvider.overrideWith(
          (ref) async => {
            'morningLiters': morningLiters,
            'morningTarget': morningTarget,
            'revenueToday': revenueToday,
            'pendingDeliveries': pendingDeliveries,
          },
        ),
        todaysDeliveriesProvider.overrideWith((ref) async => sampleDeliveries),
        dashboardCustomerNamesProvider.overrideWith(
          (ref) async =>
              customerNames ??
              const {
                'c1': 'Karthik R.',
                'c2': 'Priya S.',
              },
        ),
        dashboardMilkTypeNamesProvider.overrideWith(
          (ref) => const {'m1': 'Cow milk'},
        ),
      ],
      child: MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: const Scaffold(
            body: DashboardScreen(),
            bottomNavigationBar: AppBottomNavigation(currentIndex: 0),
          ),
        ),
      ),
    );
  }

  group('Home Dashboard UI Refinement responsive & state tests', () {
    for (final width in [320.0, 360.0, 390.0, 412.0, 600.0, 800.0]) {
      testWidgets('renders cleanly without overflow at ${width.toInt()}dp', (tester) async {
        tester.view.physicalSize = Size(width * 2, 844 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(buildTestDashboard());
        await tester.pumpAndSettle();

        expect(find.text("Today's overview"), findsOneWidget);
        expect(find.text('Your daily milk delivery operations'), findsOneWidget);
        expect(find.text('Morning dispatch'), findsOneWidget);
        expect(find.text('In progress'), findsOneWidget);
        expect(find.text("Today's revenue"), findsOneWidget);
        expect(find.text('\u20B975'), findsOneWidget);
        expect(find.text('Pending routes'), findsOneWidget);
        expect(find.text('7'), findsOneWidget);
        expect(find.text('Recent deliveries'), findsOneWidget);
        expect(find.text('Karthik R.'), findsOneWidget);
        expect(find.text('Priya S.'), findsOneWidget);
        expect(find.text('Home'), findsOneWidget);
        expect(find.text('Route'), findsOneWidget);
        expect(find.text('CRM'), findsOneWidget);
        expect(find.text('Settings'), findsOneWidget);

        if (width == 390.0) {
          // Verify both recent delivery rows are completely visible above bottom nav
          final navTop =
              tester.getTopLeft(find.byType(AppBottomNavigation)).dy;
          final secondRowBottom =
              tester.getBottomRight(find.text('Priya S.')).dy;
          expect(secondRowBottom, lessThan(navTop));
        }

        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('handles accessibility text scale 1.35x, long names, large revenue, and progress states', (tester) async {
      tester.view.physicalSize = const Size(390 * 2, 844 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Completed state + large revenue + long customer name + 1.35x scale
      await tester.pumpWidget(
        buildTestDashboard(
          morningLiters: 120.0,
          morningTarget: 120.0,
          revenueToday: 125400.0,
          pendingDeliveries: 0,
          customerNames: const {
            'c1': 'Venkatasubramanian Thirumalaisamy',
            'c2': 'Meenakshi Sundareswaran',
          },
          textScale: 1.35,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Completed'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);
      expect(find.text('\u20B91,25,400'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Venkatasubramanian Thirumalaisamy'),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Venkatasubramanian Thirumalaisamy'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Not started state (0%)
      await tester.pumpWidget(
        buildTestDashboard(
          scopeKey: const ValueKey('not_started_scope'),
          morningLiters: 0.0,
          morningTarget: 120.0,
          revenueToday: 0.0,
          pendingDeliveries: 12,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Not started'), findsOneWidget);
      expect(find.text('0%'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
