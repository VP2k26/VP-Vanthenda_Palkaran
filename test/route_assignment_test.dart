import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vanthenda_paalkaran/core/database/mock_data.dart';
import 'package:vanthenda_paalkaran/features/vendor_portal/data/repositories/delivery_repository.dart';
import 'package:vanthenda_paalkaran/features/vendor_portal/presentation/providers/delivery_provider.dart';
import 'package:vanthenda_paalkaran/features/vendor_portal/presentation/screens/delivery_routes_screen.dart';
import 'package:vanthenda_paalkaran/features/vendor_portal/presentation/screens/staff_home_screen.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Route assignment & staff-scoped delivery tests', () {
    test('DeliveryRepository assigns/reassigns staff and reorders stops', () async {
      final repo = DeliveryRepository();
      final before = await repo.fetchTodaysDeliveries();
      final firstId = before.first.id;
      final secondId = before[1].id;

      await repo.assignStopToStaff(
        deliveryId: firstId,
        staffId: 's-2',
        routeName: 'Route 2 · 2nd Cross',
      );
      await repo.reorderRouteStops([secondId, firstId]);

      final after = await repo.fetchTodaysDeliveries();
      final updatedFirst = after.firstWhere((d) => d.id == firstId);
      final updatedSecond = after.firstWhere((d) => d.id == secondId);

      expect(updatedFirst.staffId, 's-2');
      expect(updatedFirst.routeName, 'Route 2 · 2nd Cross');
      expect(updatedSecond.routeSequence, 1);
      expect(updatedFirst.routeSequence, 2);

      // Restore original assignment & sequence for subsequent tests
      await repo.assignStopToStaff(
        deliveryId: firstId,
        staffId: 's-1',
        routeName: 'Route 1 · 4th Main',
      );
      await repo.reorderRouteStops([firstId, secondId]);
    });

    testWidgets('DeliveryRoutesScreen filters by staff and shows Assign sheet', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: DeliveryRoutesScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Staff filter chips are rendered
      expect(find.text('All Staff'), findsOneWidget);
      expect(find.text('Karthi (Route 1)'), findsWidgets);

      // Tap Karthi (Route 1) filter chip
      final karthiChip = find.text('Karthi (Route 1)').first;
      await tester.tap(karthiChip);
      await tester.pumpAndSettle();

      // Tap Assign pill on del-1 to open modal sheet
      final assignDel1 = find.byKey(const ValueKey('assign-stop-del-1'));
      await tester.ensureVisible(assignDel1);
      await tester.tap(assignDel1);
      await tester.pumpAndSettle();
      expect(find.textContaining('Assign Stop #'), findsOneWidget);
      expect(find.text('Save Assignment'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('StaffHomeScreen filters deliveries to active staff session', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final staffTwo = MockDataStore.staff.firstWhere((s) => s.id == 's-2');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            activeStaffSessionProvider.overrideWith((ref) => staffTwo),
          ],
          child: const MaterialApp(home: StaffHomeScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Only Suresh's stops (del-5, del-6 -> 2 stops) are shown instead of all 8
      expect(find.textContaining('0/2 stops'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
