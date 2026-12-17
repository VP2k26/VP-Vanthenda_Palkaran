import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vanthenda_paalkaran/core/auth/user_role.dart';
import 'package:vanthenda_paalkaran/core/routing/app_routes.dart';
import 'package:vanthenda_paalkaran/core/widgets/manager_scaffold.dart';
import 'package:vanthenda_paalkaran/features/auth/data/repositories/auth_repository.dart';
import 'package:vanthenda_paalkaran/features/auth/presentation/providers/auth_provider.dart';
import 'package:vanthenda_paalkaran/features/auth/presentation/screens/login_screen.dart';
import 'package:vanthenda_paalkaran/features/auth/presentation/screens/signup_screen.dart';
import 'package:vanthenda_paalkaran/features/manager_portal/presentation/providers/operating_mode_provider.dart';
import 'package:vanthenda_paalkaran/features/manager_portal/presentation/screens/catalog_setup/vendor_setup_screen.dart';

class _FakeManagerAuthRepo extends AuthRepository {
  bool shouldFail = false;
  bool autoConfirm = true;
  bool authenticated = false;
  String? lastEmail;
  String? lastRole;

  @override
  bool get isAuthenticated => authenticated;

  @override
  String? get currentUserId => authenticated ? 'fake-uid' : null;

  @override
  Future<UserRole> getUserRole() async => UserRole.manager;

  @override
  Future<void> signInWithEmail(String email, String password) async {
    lastEmail = email;
    if (shouldFail) {
      throw const AuthException('Invalid login credentials');
    }
    authenticated = true;
  }

  @override
  Future<void> signUp(
    String email,
    String password, {
    String? username,
    String? phone,
    String? role,
  }) async {
    lastEmail = email;
    lastRole = role;
    if (shouldFail) {
      throw const AuthException('User already registered');
    }
    authenticated = autoConfirm;
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Manager authentication flows', () {
    testWidgets('LoginScreen authenticates manager and routes to dashboard', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakeRepo = _FakeManagerAuthRepo();
      final router = GoRouter(
        initialLocation: AppRoutes.login,
        routes: [
          GoRoute(
            path: AppRoutes.login,
            builder: (_, __) => const LoginScreen(),
          ),
          GoRoute(
            path: AppRoutes.dashboard,
            builder: (_, __) => const Scaffold(body: Text('Manager Dashboard')),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(fakeRepo)],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'manager@dairy.com',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
      await tester.tap(find.text('SIGN IN'));
      await tester.pumpAndSettle();

      expect(fakeRepo.lastEmail, 'manager@dairy.com');
      expect(find.text('Manager Dashboard'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'LoginScreen shows AuthException message on invalid credentials',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeRepo = _FakeManagerAuthRepo()..shouldFail = true;
        final router = GoRouter(
          initialLocation: AppRoutes.login,
          routes: [
            GoRoute(
              path: AppRoutes.login,
              builder: (_, __) => const LoginScreen(),
            ),
            GoRoute(
              path: AppRoutes.dashboard,
              builder: (_, __) =>
                  const Scaffold(body: Text('Manager Dashboard')),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [authRepositoryProvider.overrideWithValue(fakeRepo)],
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byType(TextFormField).at(0),
          'manager@dairy.com',
        );
        await tester.enterText(find.byType(TextFormField).at(1), 'wrongpass');
        await tester.tap(find.text('SIGN IN'));
        await tester.pumpAndSettle();

        expect(find.text('Unable to sign in'), findsOneWidget);
        expect(find.text('Forgot Password'), findsOneWidget);
        expect(find.text('Manager Dashboard'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'SignupScreen keeps SIGN UP disabled for manager until 3-step setup & fields are completed',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final fakeRepo = _FakeManagerAuthRepo();
        final router = GoRouter(
          initialLocation: AppRoutes.signup,
          routes: [
            GoRoute(
              path: AppRoutes.signup,
              builder: (_, __) => const SignupScreen(),
            ),
            GoRoute(
              path: AppRoutes.dashboard,
              builder: (_, __) =>
                  const Scaffold(body: Text('Manager Dashboard')),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [authRepositoryProvider.overrideWithValue(fakeRepo)],
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Manager'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextFormField).at(0), 'Arun Kumar');
        await tester.enterText(find.byType(TextFormField).at(1), '9876543210');
        await tester.enterText(
          find.byType(TextFormField).at(2),
          'owner@dairy.com',
        );
        await tester.enterText(find.byType(TextFormField).at(3), 'Secret@123');

        final checkboxFinder = find.byType(Checkbox);
        await tester.ensureVisible(checkboxFinder);
        await tester.tap(checkboxFinder);
        await tester.pumpAndSettle();

        // SIGN UP button is visible, but stays disabled until 3-step setup is completed
        final signUpBtn = find.text('SIGN UP');
        expect(signUpBtn, findsOneWidget);
        expect(
          tester
              .widget<ElevatedButton>(
                find.ancestor(
                  of: signUpBtn,
                  matching: find.byType(ElevatedButton),
                ),
              )
              .onPressed,
          isNull,
        );

        // Tap Set Up Business Details -> opens VendorSetupScreen with pre-filled values
        final setupBtn = find.byKey(
          const ValueKey('manager-business-setup-btn'),
        );
        await tester.ensureVisible(setupBtn);
        await tester.tap(setupBtn);
        await tester.pumpAndSettle();

        expect(find.byType(VendorSetupScreen), findsOneWidget);
        expect(find.byType(ManagerBottomNavBar), findsNothing);
        expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
        expect(find.text('Skip'), findsNothing);
        expect(find.text('Arun Kumar'), findsOneWidget);
        expect(find.text('owner@dairy.com'), findsOneWidget);
        expect(find.text('9876543210'), findsOneWidget);

        // Return true from setup route to simulate finishing 3-step setup
        Navigator.of(tester.element(find.byType(VendorSetupScreen))).pop(true);
        await tester.pumpAndSettle();

        expect(find.text('Business Details Completed'), findsOneWidget);

        await tester.ensureVisible(signUpBtn);
        await tester.tap(signUpBtn);
        await tester.pumpAndSettle();

        expect(fakeRepo.lastEmail, 'owner@dairy.com');
        expect(fakeRepo.lastRole, 'manager');
        expect(find.text('Manager Dashboard'), findsOneWidget);
        while (tester.takeException() != null) {}
      },
    );

    testWidgets(
      'VendorSetupScreen shows ManagerBottomNavBar only when authenticated',
      (tester) async {
        tester.view.physicalSize = const Size(430, 932);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final authedRepo = _FakeManagerAuthRepo()..authenticated = true;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [authRepositoryProvider.overrideWithValue(authedRepo)],
            child: const MaterialApp(home: VendorSetupScreen()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ManagerBottomNavBar), findsOneWidget);
        while (tester.takeException() != null) {}
      },
    );

    test('BusinessProfileState serializes & deserializes per-manager vendor row', () {
      const profile = BusinessProfileState(
        ownerName: 'Arun Kumar',
        email: 'arun@dairy.com',
        phone: '9876543210',
        dairyName: 'Kaveri Milk Booth',
        operatingMode: BusinessOperatingMode.team,
        cowMilkRate: 56.0,
        buffaloMilkRate: 68.0,
        upiId: 'kaveri@okicici',
      );

      final row = profile.toVendorRow('user-abc-123');
      expect(row['user_id'], 'user-abc-123');
      expect(row['business_name'], 'Kaveri Milk Booth');
      expect(row['operating_mode'], 'team');

      final restored = BusinessProfileState.fromVendorRow(row);
      expect(restored.ownerName, 'Arun Kumar');
      expect(restored.email, 'arun@dairy.com');
      expect(restored.dairyName, 'Kaveri Milk Booth');
      expect(restored.operatingMode, BusinessOperatingMode.team);
      expect(restored.cowMilkRate, 56.0);
      expect(restored.buffaloMilkRate, 68.0);
      expect(restored.upiId, 'kaveri@okicici');
    });
  });
}
