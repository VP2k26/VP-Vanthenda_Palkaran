import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vanthenda_paalkaran/features/auth/presentation/screens/login_screen.dart';
import 'package:vanthenda_paalkaran/features/vendor_portal/data/repositories/delivery_repository.dart';
import 'package:vanthenda_paalkaran/features/vendor_portal/presentation/screens/staff_notifications_screen.dart';
import 'package:vanthenda_paalkaran/features/vendor_portal/presentation/screens/staff_portal_shell.dart';
import 'package:vanthenda_paalkaran/features/vendor_portal/presentation/widgets/staff_portal_widgets.dart';

class _FakeStaffDeliveryRepo extends DeliveryRepository {
  @override
  Future<List<DeliveryModel>> fetchTodaysDeliveries() async {
    final now = DateTime.now();
    return [
      DeliveryModel(
        id: 'st-1',
        vendorId: 'v-1',
        customerId: 'c-1',
        milkTypeId: 'mt-1',
        deliveryDate: now,
        session: 'morning',
        quantity: 1.5,
        pricePerLiter: 50,
        totalAmount: 75,
        isDelivered: false,
        isExtraMilk: false,
        routeSequence: 1,
        streetNote: '4th Main Road, Door 14/A',
      ),
    ];
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('StaffPortalShell & new screens responsive tests', () {
    for (final width in <double>[320, 390, 800]) {
      testWidgets('StaffPortalShell navigates all 4 tabs at ${width.toInt()}px',
          (tester) async {
        tester.view.physicalSize = Size(width, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              deliveryRepositoryProvider
                  .overrideWithValue(_FakeStaffDeliveryRepo()),
            ],
            child: const MaterialApp(home: StaffPortalShell()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text("Today's Shift Dispatch"), findsOneWidget);

        await tester.tap(find.text('Route'));
        await tester.pumpAndSettle();
        expect(find.text("Today's Route"), findsOneWidget);

        await tester.tap(find.text('History'));
        await tester.pumpAndSettle();
        expect(find.text('Fulfillment Tracker'), findsOneWidget);

        await tester.tap(find.text('Profile'));
        await tester.pumpAndSettle();
        expect(find.text('Staff Profile'), findsOneWidget);

        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('StaffNotificationsScreen renders & filters at 320px 1.3x',
        (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: const StaffNotificationsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Rider Alerts'), findsOneWidget);
      await tester.tap(find.text('Mark all read'));
      await tester.pumpAndSettle();
      expect(find.text('0 unread notifications'), findsOneWidget);
    });

    testWidgets('DeliveryEntrySheet supports Skipped status & notes',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      DeliveryEntryResult? captured;
      final sample = DeliveryModel(
        id: 'd-1',
        vendorId: 'v-1',
        customerId: 'c-1',
        milkTypeId: 'mt-1',
        deliveryDate: DateTime.now(),
        session: 'morning',
        quantity: 1.5,
        pricePerLiter: 50,
        totalAmount: 75,
        isDelivered: false,
        isExtraMilk: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () async {
                  captured = await DeliveryEntrySheet.show(
                    ctx,
                    delivery: sample,
                    customerName: 'Ramesh Kumar',
                    address: '4th Main Road',
                    milkTypeName: 'Pure Cow Milk',
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Skipped'));
      await tester.pumpAndSettle();
      expect(find.text('Door Locked'), findsOneWidget);

      await tester.tap(find.text('Confirm Delivery'));
      await tester.pumpAndSettle();

      expect(captured?.status, DeliveryEntryStatus.skipped);
      expect(captured?.skipReason, 'Door Locked');
    });

    testWidgets(
        'LoginScreen single login sends masked OTP only for manager-registered staff',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(home: LoginScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Single login form (no mode toggle tabs)
      expect(find.text('Staff Mobile OTP'), findsNothing);
      expect(find.text('SIGN IN'), findsOneWidget);

      // Unregistered mobile number is rejected
      await tester.enterText(find.byType(TextFormField).at(0), '9999999999');
      await tester.enterText(find.byType(TextFormField).at(1), '1234');
      await tester.tap(find.text('SIGN IN'));
      await tester.pumpAndSettle();
      expect(find.textContaining('not registered by a manager'), findsOneWidget);
      expect(find.text('VERIFY & SIGN IN'), findsNothing);

      // Manager-registered staff phone (Karthi: 9840999001) triggers masked OTP
      await tester.enterText(find.byType(TextFormField).at(0), '9840999001');
      await tester.tap(find.text('SIGN IN'));
      await tester.pumpAndSettle();
      expect(find.textContaining('xxxxxx9001'), findsOneWidget);
      expect(find.textContaining('Karthi (Route 1)'), findsOneWidget);
      expect(find.text('VERIFY & SIGN IN'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
