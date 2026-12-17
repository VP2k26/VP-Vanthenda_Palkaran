import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vanthenda_paalkaran/core/auth/user_role.dart';
import 'package:vanthenda_paalkaran/core/config/app_config.dart';
import 'package:vanthenda_paalkaran/core/database/hive_service.dart';
import 'package:vanthenda_paalkaran/core/localization/app_localizations.dart';
import 'package:vanthenda_paalkaran/core/routing/app_routes.dart';
import 'package:vanthenda_paalkaran/core/transitions/animated_splash_transition.dart';
import 'package:vanthenda_paalkaran/features/auth/data/repositories/auth_repository.dart';
import 'package:vanthenda_paalkaran/features/auth/presentation/providers/auth_provider.dart';
import 'package:vanthenda_paalkaran/features/auth/presentation/screens/splash_screen.dart';
import 'package:vanthenda_paalkaran/features/manager_portal/presentation/providers/operating_mode_provider.dart';
import 'package:vanthenda_paalkaran/main.dart';

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository({
    this.authenticated = false,
    this.userId,
    this.role = UserRole.unknown,
    this.onRefreshSession,
  });

  bool authenticated;
  String? userId;
  UserRole role;
  Future<void> Function()? onRefreshSession;
  int refreshCount = 0;
  int signOutCount = 0;

  @override
  bool get isAuthenticated => authenticated;

  @override
  String? get currentUserId => authenticated ? userId : null;

  @override
  Future<UserRole> getUserRole() async => role;

  @override
  Future<void> refreshSession() async {
    refreshCount++;
    if (onRefreshSession != null) {
      await onRefreshSession!();
    }
  }

  @override
  Future<void> signOut() async {
    signOutCount++;
    authenticated = false;
  }
}

void main() {
  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('vp_offline_startup_');
    Hive.init(tempDir.path);
    await HiveService.init(initFlutter: false);
  });

  tearDownAll(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  setUp(() async {
    await HiveService.settingsBox.clear();
    await HiveService.deliveriesBox.clear();
    await HiveService.customersBox.clear();
  });

  group('Phase 1 — Offline Startup, Splash & Session Restoration', () {
    test('TEST 05 & 15: First install or signed-out user never enters portal via cached role', () async {
      final box = Hive.box(AppConfig.hiveSettingsBox);
      await box.put('offline_cached_user_role', UserRole.manager.name);
      await box.put('offline_cached_user_id', 'user-1');

      final fakeRepo = _FakeAuthRepository(authenticated: false);
      final container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(fakeRepo)],
      );
      addTearDown(container.dispose);

      final route = await container
          .read(authNotifierProvider.notifier)
          .restoreSessionRoute();

      expect(route, AppRoutes.language);
      expect(
        container.read(authSessionStatusProvider),
        AuthSessionStatus.unauthenticated,
      );
      expect(container.read(activeUserRoleProvider), UserRole.unknown);
    });

    test('TEST 02, 04 & 06: Returning manager reaches dashboard immediately even if refreshSession never completes', () async {
      final box = Hive.box(AppConfig.hiveSettingsBox);
      await box.put('offline_cached_user_role', UserRole.manager.name);
      await box.put('offline_cached_user_id', 'mgr-1');
      await box.put(
        'vendor_profile_mgr-1',
        const BusinessProfileState(
          ownerName: 'Sundar',
          dairyName: 'Kaveri Dairy',
          upiId: 'kaveri@okaxis',
          address: '12 Main Rd',
          cowMilkRate: 58.0,
        ).toVendorRow('mgr-1'),
      );

      final neverCompleting = Completer<void>();
      final fakeRepo = _FakeAuthRepository(
        authenticated: true,
        userId: 'mgr-1',
        role: UserRole.manager,
        onRefreshSession: () => neverCompleting.future,
      );

      final container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(fakeRepo)],
      );
      addTearDown(container.dispose);

      final route = await container
          .read(authNotifierProvider.notifier)
          .restoreSessionRoute()
          .timeout(const Duration(seconds: 1));

      expect(route, AppRoutes.dashboard);
      expect(
        container.read(authSessionStatusProvider),
        AuthSessionStatus.offlineEligible,
      );
      expect(container.read(businessProfileProvider).dairyName, 'Kaveri Dairy');
      expect(container.read(businessProfileProvider).upiId, 'kaveri@okaxis');
    });

    test('TEST 19 & 20: Staff and Customer returning users open their authorized portals offline', () async {
      final box = Hive.box(AppConfig.hiveSettingsBox);

      // Staff
      await box.put('offline_cached_user_role', UserRole.staff.name);
      await box.put('offline_cached_user_id', 'staff-1');
      final staffRepo = _FakeAuthRepository(
        authenticated: true,
        userId: 'staff-1',
        role: UserRole.staff,
        onRefreshSession: () async => throw const SocketException('Offline'),
      );
      final staffContainer = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(staffRepo)],
      );
      addTearDown(staffContainer.dispose);
      expect(
        await staffContainer.read(authNotifierProvider.notifier).restoreSessionRoute(),
        AppRoutes.staffHome,
      );

      // Customer
      await box.put('offline_cached_user_role', UserRole.customer.name);
      await box.put('offline_cached_user_id', 'cust-1');
      final custRepo = _FakeAuthRepository(
        authenticated: true,
        userId: 'cust-1',
        role: UserRole.customer,
        onRefreshSession: () async => throw const SocketException('Offline'),
      );
      final custContainer = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(custRepo)],
      );
      addTearDown(custContainer.dispose);
      expect(
        await custContainer.read(authNotifierProvider.notifier).restoreSessionRoute(),
        AppRoutes.customerHome,
      );
    });

    test('TEST 16 & 17: Account switch clears previous role; invalid refresh token forces reauth while preserving Hive pending data', () async {
      final box = Hive.box(AppConfig.hiveSettingsBox);
      await box.put('offline_cached_user_role', UserRole.manager.name);
      await box.put('offline_cached_user_id', 'mgr-old');
      await box.put(
        'vendor_profile_mgr-old',
        const BusinessProfileState(dairyName: 'Old Dairy').toVendorRow('mgr-old'),
      );
      await box.put('vendor_profile_pending_sync_mgr-old', true);

      final fakeRepo = _FakeAuthRepository(
        authenticated: true,
        userId: 'mgr-new',
        role: UserRole.manager,
        onRefreshSession: () async => throw const AuthException(
          'Invalid Refresh Token',
          code: 'refresh_token_not_found',
        ),
      );
      final container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(fakeRepo)],
      );
      addTearDown(container.dispose);

      final route = await container
          .read(authNotifierProvider.notifier)
          .restoreSessionRoute();

      expect(route, AppRoutes.login);
      expect(fakeRepo.signOutCount, 1);
      expect(
        container.read(authSessionStatusProvider),
        AuthSessionStatus.reauthenticationRequired,
      );
      // Pending Hive data for mgr-old remains intact
      expect(box.get('vendor_profile_pending_sync_mgr-old'), isTrue);
      expect((box.get('vendor_profile_mgr-old') as Map)['business_name'], 'Old Dairy');
    });

    testWidgets('TEST 21 & 23: SplashScreen shows recovery UI when local init fails and AnimatedSplashTransition completes once on error', (tester) async {
      // Test 21: Local init failure shows recovery UI
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            startupInitErrorProvider.overrideWith((ref) => 'local_storage_init_failed'),
          ],
          child: const MaterialApp(home: SplashScreen()),
        ),
      );

      // Wait for fallback/animation completion timer to fire
      await tester.pump(const Duration(milliseconds: 2300));
      await tester.pump();

      expect(
        find.text(AppLocalizations.tr('en', 'startup_recovery_title')),
        findsOneWidget,
      );
      expect(find.text(AppLocalizations.tr('en', 'auth_action_retry')), findsOneWidget);

      // Test 07 & 23: AnimatedSplashTransition triggers onAnimationComplete at most once
      int completions = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: AnimatedSplashTransition(
            backgroundDuration: const Duration(milliseconds: 100),
            holdDuration: const Duration(milliseconds: 50),
            onAnimationComplete: () => completions++,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1000));
      expect(completions, 1);
    });
  });

  group('Phase 2 — Local-First Profile, Pending Draft Protection & Revision Race', () {
    test('TEST 09 & 11: Pending signup draft is migrated locally and NOT deleted when offline', () async {
      final box = Hive.box(AppConfig.hiveSettingsBox);
      const email = 'owner@dairy.in';
      const userId = 'uid-pending-1';

      final repo = VendorProfileRepository();
      await repo.savePendingProfileForEmail(
        email,
        const BusinessProfileState(
          ownerName: 'Arun',
          email: email,
          dairyName: 'Arun Milk Booth',
          upiId: 'arun@upi',
          cowMilkRate: 62.0,
        ),
      );

      final local = repo.loadLocalProfile(
        overrideUserId: userId,
        overrideEmail: email,
      );
      expect(local, isNotNull);
      expect(local!.dairyName, 'Arun Milk Booth');
      expect(local.upiId, 'arun@upi');
      // Pending draft must still exist until remote sync is confirmed
      expect(box.get('pending_vendor_profile_$email'), isNotNull);
      expect(box.get('vendor_profile_pending_sync_$userId'), isTrue);

      // Even if remote refresh runs while Supabase is uninitialized/offline,
      // draft must remain recoverable
      await repo.refreshRemoteProfile(
        overrideUserId: userId,
        overrideEmail: email,
      );
      expect(box.get('pending_vendor_profile_$email'), isNotNull);
      expect(box.get('vendor_profile_$userId'), isNotNull);
    });

    test('TEST 10 & 22: Legacy rows remain readable and complete local profile is never overwritten by incomplete draft', () async {
      final box = Hive.box(AppConfig.hiveSettingsBox);
      const userId = 'uid-legacy-1';
      const email = 'legacy@dairy.in';

      // Legacy row missing Phase 4 geospatial columns
      await box.put('vendor_profile_$userId', {
        'user_id': userId,
        'business_name': 'Heritage Booth',
        'owner_name': 'Kumar',
        'upi_id': 'heritage@okicici',
        'cow_milk_rate': 55,
      });

      // Older incomplete email draft
      await box.put('pending_vendor_profile_$email', {
        'user_id': 'pending',
        'business_name': '',
        'owner_name': 'Kumar Old',
      });

      final repo = VendorProfileRepository();
      final loaded = repo.loadLocalProfile(
        overrideUserId: userId,
        overrideEmail: email,
      );

      expect(loaded, isNotNull);
      expect(loaded!.dairyName, 'Heritage Booth');
      expect(loaded.upiId, 'heritage@okicici');
      expect(loaded.cowMilkRate, 55.0);
    });

    test('TEST 08 & 14: saveProfileDetailed persists local revision & pending flag immediately', () async {
      final box = Hive.box(AppConfig.hiveSettingsBox);
      const userId = 'uid-rev-1';
      final repo = VendorProfileRepository();

      final res1 = await repo.saveProfileDetailed(
        const BusinessProfileState(dairyName: 'Dairy V1', cowMilkRate: 50.0),
        overrideUserId: userId,
      );
      expect(res1.localSaved, isTrue);
      expect(res1.remoteSynced, isFalse); // Supabase uninitialized in unit test
      expect(res1.pendingSync, isTrue);
      expect(res1.revision, 1);

      final res2 = await repo.saveProfileDetailed(
        const BusinessProfileState(dairyName: 'Dairy V2', cowMilkRate: 55.0),
        overrideUserId: userId,
      );
      expect(res2.revision, 2);
      expect(box.get('vendor_profile_revision_$userId'), 2);
      expect(box.get('vendor_profile_pending_sync_$userId'), isTrue);
      expect((box.get('vendor_profile_$userId') as Map)['cow_milk_rate'], 55.0);
    });
  });
}
