import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../data/repositories/auth_repository.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/errors/auth_error_handler.dart';
import '../../../../core/errors/auth_failure.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/database/supabase_service.dart';
import '../../../../core/auth/user_role.dart';
import '../../../manager_portal/presentation/providers/operating_mode_provider.dart';

part 'auth_provider.g.dart';

enum AuthSessionStatus {
  initializing,
  unauthenticated,
  authenticated,
  offlineEligible,
  reauthenticationRequired,
  profileSetupRequired,
  startupRecoveryRequired,
}

final authSessionStatusProvider = StateProvider<AuthSessionStatus>(
  (ref) => AuthSessionStatus.initializing,
);

final activeUserRoleProvider = StateProvider<UserRole>(
  (ref) => UserRole.unknown,
);

@riverpod
AuthRepository authRepository(AuthRepositoryRef ref) => AuthRepository();

@riverpod
class AuthNotifier extends _$AuthNotifier {
  static const _cachedRoleKey = 'offline_cached_user_role';
  static const _cachedUserIdKey = 'offline_cached_user_id';

  @override
  AsyncValue<void> build() => const AsyncData(null);

  void clearError() {
    if (state.hasError) {
      state = const AsyncData(null);
    }
  }

  Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    if (state.isLoading) return null;
    state = const AsyncLoading();
    try {
      await ref.read(authRepositoryProvider).signInWithEmail(email, password);
      state = const AsyncData(null);
      return await _routeForRole();
    } catch (e, st) {
      final failure = AuthErrorHandler.handle(
        e,
        operation: AuthOperation.signIn,
        stackTrace: st,
      );
      state = AsyncError(failure, st);
      return null;
    }
  }

  Future<bool> signInWithOtp({required String phone}) async {
    if (state.isLoading) return false;
    state = const AsyncLoading();
    try {
      await ref.read(authRepositoryProvider).signInWithPhone(phone);
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      final failure = AuthErrorHandler.handle(
        e,
        operation: AuthOperation.otpSend,
        stackTrace: st,
      );
      state = AsyncError(failure, st);
      return false;
    }
  }

  Future<String?> verifyOtp({
    required String phone,
    required String otp,
  }) async {
    if (state.isLoading) return null;
    state = const AsyncLoading();
    try {
      await ref.read(authRepositoryProvider).verifyOtp(phone, otp);
      state = const AsyncData(null);
      return await _routeForRole();
    } catch (e, st) {
      final failure = AuthErrorHandler.handle(
        e,
        operation: AuthOperation.otpVerify,
        stackTrace: st,
      );
      state = AsyncError(failure, st);
      return null;
    }
  }

  /// Returns route on success (auto-confirmed), or null if email verification needed.
  Future<String?> signUp({
    required String email,
    required String password,
    String? username,
    String? phone,
    String? role,
  }) async {
    if (state.isLoading) return null;
    state = const AsyncLoading();
    try {
      await ref.read(authRepositoryProvider).signUp(
            email,
            password,
            username: username,
            phone: phone,
            role: role,
          );
      state = const AsyncData(null);
      // If Supabase auto-confirms, user is immediately logged in
      if (ref.read(authRepositoryProvider).isAuthenticated) {
        await _cacheRoleFromString(role);
        if (role == 'manager' || role == 'vendor_admin') {
          return AppRoutes.setupProfile;
        } else if (role == 'vendor' || role == 'staff') {
          return AppRoutes.staffHome;
        } else {
          return AppRoutes.customerHome;
        }
      }
      return null; // email verification required
    } catch (e, st) {
      final failure = AuthErrorHandler.handle(
        e,
        operation: AuthOperation.signUp,
        stackTrace: st,
      );
      state = AsyncError(failure, st);
      return null;
    }
  }

  Future<bool> resendVerificationEmail({required String email}) async {
    if (state.isLoading) return false;
    state = const AsyncLoading();
    try {
      await ref.read(authRepositoryProvider).resendVerificationEmail(email);
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      final failure = AuthErrorHandler.handle(
        e,
        operation: AuthOperation.resendVerification,
        stackTrace: st,
      );
      state = AsyncError(failure, st);
      return false;
    }
  }

  Future<bool> resetPassword({required String email}) async {
    if (state.isLoading) return false;
    state = const AsyncLoading();
    try {
      await ref.read(authRepositoryProvider).resetPasswordForEmail(email);
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      final failure = AuthErrorHandler.handle(
        e,
        operation: AuthOperation.resetPassword,
        stackTrace: st,
      );
      state = AsyncError(failure, st);
      return false;
    }
  }

  Future<bool> updatePassword({
    required String password,
    required String confirmPassword,
  }) async {
    if (password != confirmPassword) {
      final failure = AuthErrorHandler.passwordMismatch();
      state = AsyncError(failure, StackTrace.current);
      return false;
    }
    if (state.isLoading) return false;
    state = const AsyncLoading();
    try {
      await ref.read(authRepositoryProvider).updatePassword(password);
      state = const AsyncData(null);
      return true;
    } catch (e, st) {
      final failure = AuthErrorHandler.handle(
        e,
        operation: AuthOperation.updatePassword,
        stackTrace: st,
      );
      state = AsyncError(failure, st);
      return false;
    }
  }

  Future<void> signOut() async {
    state = const AsyncLoading();
    try {
      await ref.read(authRepositoryProvider).signOut();
      await _clearCachedSessionMeta();
      ref.read(businessProfileProvider.notifier).reset();
      ref.read(activeUserRoleProvider.notifier).state = UserRole.unknown;
      ref.read(authSessionStatusProvider.notifier).state =
          AuthSessionStatus.unauthenticated;
      state = const AsyncData(null);
    } catch (e, st) {
      final failure = AuthErrorHandler.handle(
        e,
        operation: AuthOperation.signOut,
        stackTrace: st,
      );
      state = AsyncError(failure, st);
    }
  }

  /// Local-first offline-eligible session restoration for SplashScreen.
  /// - Never grants portal access from cached role alone when unauthenticated.
  /// - Returns eligible returning users to their portal immediately without
  ///   awaiting network calls, then validates session & refreshes in background.
  Future<String> restoreSessionRoute() async {
    final repo = ref.read(authRepositoryProvider);
    final currentUserId = repo.currentUserId;

    if (!repo.isAuthenticated || currentUserId == null) {
      ref.read(activeUserRoleProvider.notifier).state = UserRole.unknown;
      ref.read(authSessionStatusProvider.notifier).state =
          AuthSessionStatus.unauthenticated;
      if (kDebugMode) {
        debugPrint('[AUTH] No local session; routing to language');
      }
      return AppRoutes.language;
    }

    final cachedUserId = _readCachedUserId();
    final cachedRole = _readCachedRole();

    // Account switch protection: never reuse another account's cached role
    if (cachedUserId != null && cachedUserId != currentUserId) {
      await _clearCachedSessionMeta();
      ref.read(businessProfileProvider.notifier).reset();
    }

    final isAccountMatched =
        cachedUserId == currentUserId &&
        cachedRole != null &&
        cachedRole != UserRole.unknown;

    if (isAccountMatched) {
      if (kDebugMode) {
        debugPrint('[AUTH] Local session restored (role=${cachedRole.name})');
        debugPrint('[AUTH] Offline eligibility evaluated: eligible');
      }
      if (cachedRole == UserRole.manager || cachedRole == UserRole.vendor) {
        ref.read(businessProfileProvider.notifier).loadLocalForCurrentManager(
              overrideUserId: currentUserId,
              overrideEmail: repo.currentUserEmail,
            );
      }
      ref.read(activeUserRoleProvider.notifier).state = cachedRole;
      ref.read(authSessionStatusProvider.notifier).state =
          AuthSessionStatus.offlineEligible;

      unawaited(
        _validateSessionAndRefreshInBackground(
          expectedUserId: currentUserId,
          expectedRole: cachedRole,
        ),
      );
      final targetRoute = _routeFromUserRole(cachedRole);
      if (kDebugMode) {
        debugPrint('[ROUTER] Authorized portal selected: $targetRoute');
      }
      return targetRoute;
    }

    // Uncached or unverified role: perform bounded remote validation
    try {
      await repo.refreshSession();
      return await _routeForRole();
    } catch (e, st) {
      final failure = AuthErrorHandler.handle(
        e,
        operation: AuthOperation.sessionRestore,
        stackTrace: st,
      );

      if (failure.requiresReauthentication) {
        try {
          await repo.signOut();
        } catch (_) {}
        await _clearCachedSessionMeta();
        ref.read(businessProfileProvider.notifier).reset();
        ref.read(activeUserRoleProvider.notifier).state = UserRole.unknown;
        ref.read(authSessionStatusProvider.notifier).state =
            AuthSessionStatus.reauthenticationRequired;
        state = AsyncError(failure, st);
        return AppRoutes.login;
      }

      // Temporary network outage: keep authenticated user signed in when a
      // role can be resolved from the session/repository without signing out.
      final fallbackRole = await repo.getUserRole();
      if (fallbackRole != UserRole.unknown) {
        if (fallbackRole == UserRole.manager ||
            fallbackRole == UserRole.vendor) {
          ref.read(businessProfileProvider.notifier).loadLocalForCurrentManager(
                overrideUserId: currentUserId,
                overrideEmail: repo.currentUserEmail,
              );
        }
        ref.read(activeUserRoleProvider.notifier).state = fallbackRole;
        ref.read(authSessionStatusProvider.notifier).state =
            AuthSessionStatus.offlineEligible;
        return _routeFromUserRole(fallbackRole);
      }

      ref.read(activeUserRoleProvider.notifier).state = UserRole.unknown;
      ref.read(authSessionStatusProvider.notifier).state =
          AuthSessionStatus.unauthenticated;
      return AppRoutes.login;
    }
  }

  Future<void> _validateSessionAndRefreshInBackground({
    required String expectedUserId,
    required UserRole expectedRole,
  }) async {
    final repo = ref.read(authRepositoryProvider);
    try {
      await repo.refreshSession();
      if (repo.currentUserId != expectedUserId) return;

      final verifiedRole = await repo.getUserRole();
      if (repo.currentUserId != expectedUserId) return;

      if (verifiedRole != UserRole.unknown) {
        await _cacheRole(verifiedRole, expectedUserId);
        ref.read(activeUserRoleProvider.notifier).state = verifiedRole;
      }
      ref.read(authSessionStatusProvider.notifier).state =
          AuthSessionStatus.authenticated;

      if (expectedRole == UserRole.manager || expectedRole == UserRole.vendor) {
        await ref
            .read(businessProfileProvider.notifier)
            .refreshFromRemoteInBackground();
      }
    } catch (e, st) {
      if (repo.currentUserId != expectedUserId) return;
      final failure = AuthErrorHandler.handle(
        e,
        operation: AuthOperation.sessionRestore,
        stackTrace: st,
      );
      if (failure.requiresReauthentication) {
        try {
          await repo.signOut();
        } catch (_) {}
        await _clearCachedSessionMeta();
        ref.read(businessProfileProvider.notifier).reset();
        ref.read(activeUserRoleProvider.notifier).state = UserRole.unknown;
        ref.read(authSessionStatusProvider.notifier).state =
            AuthSessionStatus.reauthenticationRequired;
      }
    }
  }

  Future<String> _routeForRole() async {
    final repo = ref.read(authRepositoryProvider);
    final role = await repo.getUserRole();
    await _cacheRole(role, repo.currentUserId);
    ref.read(activeUserRoleProvider.notifier).state = role;
    ref.read(authSessionStatusProvider.notifier).state =
        role == UserRole.unknown
            ? AuthSessionStatus.profileSetupRequired
            : AuthSessionStatus.authenticated;
    if (role == UserRole.manager || role == UserRole.vendor) {
      await ref.read(businessProfileProvider.notifier).loadForCurrentManager();
    }
    return _routeFromUserRole(role);
  }

  static String _routeFromUserRole(UserRole role) {
    switch (role) {
      case UserRole.manager:
      case UserRole.vendor:
        return AppRoutes.dashboard;
      case UserRole.customer:
        return AppRoutes.customerHome;
      case UserRole.staff:
        return AppRoutes.staffHome;
      case UserRole.unknown:
        return AppRoutes.setupProfile;
    }
  }

  Future<void> _cacheRole(UserRole role, String? userId) async {
    try {
      if (Hive.isBoxOpen(AppConfig.hiveSettingsBox)) {
        final box = Hive.box(AppConfig.hiveSettingsBox);
        await box.put(_cachedRoleKey, role.name);
        if (userId != null) {
          await box.put(_cachedUserIdKey, userId);
        }
      }
    } catch (_) {}
  }

  Future<void> _cacheRoleFromString(String? role) async {
    if (role == 'manager' || role == 'vendor_admin') {
      await _cacheRole(
        UserRole.manager,
        ref.read(authRepositoryProvider).currentUserId,
      );
    } else if (role == 'vendor' || role == 'staff') {
      await _cacheRole(
        UserRole.staff,
        ref.read(authRepositoryProvider).currentUserId,
      );
    } else if (role == 'customer') {
      await _cacheRole(
        UserRole.customer,
        ref.read(authRepositoryProvider).currentUserId,
      );
    }
  }

  String? _readCachedUserId() {
    try {
      if (Hive.isBoxOpen(AppConfig.hiveSettingsBox)) {
        final raw = Hive.box(AppConfig.hiveSettingsBox).get(_cachedUserIdKey);
        if (raw is String && raw.isNotEmpty) return raw;
      }
    } catch (_) {}
    return null;
  }

  UserRole? _readCachedRole() {
    try {
      if (Hive.isBoxOpen(AppConfig.hiveSettingsBox)) {
        final raw = Hive.box(AppConfig.hiveSettingsBox).get(_cachedRoleKey);
        if (raw is String) {
          for (final r in UserRole.values) {
            if (r.name == raw) return r;
          }
        }
      }
    } catch (_) {}
    return null;
  }

  Future<void> _clearCachedSessionMeta() async {
    try {
      if (Hive.isBoxOpen(AppConfig.hiveSettingsBox)) {
        final box = Hive.box(AppConfig.hiveSettingsBox);
        await box.delete(_cachedRoleKey);
        await box.delete(_cachedUserIdKey);
      }
    } catch (_) {}
  }

  /// Static helper for backward compatibility.
  static Future<String> routeForRole() async {
    final role = await SupabaseService.getUserRole();
    return _routeFromUserRole(role);
  }
}
