import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vanthenda_paalkaran/features/vendor_portal/data/repositories/delivery_repository.dart';
import 'package:vanthenda_paalkaran/features/vendor_portal/presentation/screens/staff_home_screen.dart';

class _FakeDeliveryRepository extends DeliveryRepository {
  final List<DeliveryModel> _items;

  _FakeDeliveryRepository(this._items);

  @override
  Future<List<DeliveryModel>> fetchTodaysDeliveries() async => List.of(_items);

  @override
  Future<void> toggleDeliveryStatus(String deliveryId) async {
    final idx = _items.indexWhere((d) => d.id == deliveryId);
    if (idx != -1) {
      final curr = _items[idx];
      _items[idx] = curr.copyWith(
        isDelivered: !curr.isDelivered,
        deliveredAt: !curr.isDelivered ? DateTime.now() : null,
      );
    }
  }
}

List<DeliveryModel> _sampleStops() {
  final now = DateTime.now();
  return [
    DeliveryModel(
      id: 's-1',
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
      streetNote: '4th Main Road, Door 14/A',
      deliveredAt: now,
    ),
    DeliveryModel(
      id: 's-2',
      vendorId: 'v-1',
      customerId: 'c-2',
      milkTypeId: 'mt-1',
      deliveryDate: now,
      session: 'morning',
      quantity: 1.5,
      pricePerLiter: 50,
      totalAmount: 75,
      isDelivered: false,
      isExtraMilk: false,
      routeSequence: 2,
      streetNote: '5th Main Road, Door 3',
    ),
    DeliveryModel(
      id: 's-3',
      vendorId: 'v-1',
      customerId: 'c-3',
      milkTypeId: 'mt-2',
      deliveryDate: now,
      session: 'evening',
      quantity: 2.0,
      pricePerLiter: 65,
      totalAmount: 130,
      isDelivered: false,
      isExtraMilk: false,
      routeSequence: 3,
      streetNote: '2nd Cross St, Door 8',
    ),
  ];
}

Widget _buildTestApp(
  DeliveryRepository repo, {
  double textScale = 1.0,
}) {
  return ProviderScope(
    overrides: [
      deliveryRepositoryProvider.overrideWithValue(repo),
    ],
    child: MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
      home: const StaffHomeScreen(),
    ),
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('StaffHomeScreen responsive widths', () {
    const widths = <double>[320, 360, 390, 412, 480, 600, 800];

    for (final width in widths) {
      testWidgets('renders without overflow at ${width.toInt()}px', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final repo = _FakeDeliveryRepository(_sampleStops());
        await tester.pumpWidget(_buildTestApp(repo));
        await tester.pumpAndSettle();

        expect(find.text("Today's Route"), findsOneWidget);
        expect(find.text('Map View'), findsOneWidget);
        expect(find.text('List View'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('renders without overflow at 320px with 1.3x text scale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final repo = _FakeDeliveryRepository(_sampleStops());
      await tester.pumpWidget(_buildTestApp(repo, textScale: 1.3));
      await tester.pumpAndSettle();

      expect(find.text("Today's Route"), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('StaffHomeScreen interactions', () {
    testWidgets('toggles Map/List view, filters shifts, and completes stop', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final repo = _FakeDeliveryRepository(_sampleStops());
      await tester.pumpWidget(_buildTestApp(repo));
      await tester.pumpAndSettle();

      // Switch to List View
      await tester.tap(find.text('List View'));
      await tester.pumpAndSettle();
      expect(find.text('Deliver'), findsNWidgets(2));

      // Filter by Evening
      await tester.tap(find.text('Evening (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Deliver'), findsOneWidget);

      // Complete stop
      await tester.tap(find.text('Deliver'));
      await tester.pumpAndSettle();
      expect(find.text('Done'), findsOneWidget);
    });
  });
}
