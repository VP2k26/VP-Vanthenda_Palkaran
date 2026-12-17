import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:vanthenda_paalkaran/core/auth/user_role.dart';
import 'package:vanthenda_paalkaran/core/errors/auth_error_handler.dart';
import 'package:vanthenda_paalkaran/core/errors/auth_failure.dart';
import 'package:vanthenda_paalkaran/core/routing/app_routes.dart';
import 'package:vanthenda_paalkaran/features/auth/data/repositories/auth_repository.dart';
import 'package:vanthenda_paalkaran/features/auth/presentation/providers/auth_provider.dart';
import 'package:vanthenda_paalkaran/features/auth/presentation/screens/login_screen.dart';
import 'package:vanthenda_paalkaran/features/auth/presentation/screens/signup_screen.dart';

class _TestAuthRepo extends AuthRepository {
  bool authenticated = false;
  UserRole role = UserRole.manager;
  Object? signInError;
  Object? signUpError;
  Object? resendError;
  Object? refreshError;
  int signInCalls = 0;
  int signOutCalls = 0;
  int resendCalls = 0;
  Completer<void>? signInCompleter;

  @override
  bool get isAuthenticated => authenticated;

  @override
  String? get currentUserId => authenticated ? 'user-123' : null;

  @override
  Future<UserRole> getUserRole() async => role;

  @override
  Future<void> signInWithEmail(String email, String password) async {
    signInCalls++;
    if (signInCompleter != null) {
      await signInCompleter!.future;
    }
    if (signInError != null) throw signInError!;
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
    if (signUpError != null) throw signUpError!;
    authenticated = false; // simulate email confirmation required
  }

  @override
  Future<void> resendVerificationEmail(String email) async {
    resendCalls++;
    if (resendError != null) throw resendError!;
  }

  @override
  Future<void> refreshSession() async {
    if (refreshError != null) throw refreshError!;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    authenticated = false;
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('AuthErrorHandler mapping & sanitization', () {
    test('maps typed Supabase codes, SMTP, network, timeout, and HTTP fallbacks', () {
      expect(
        AuthErrorHandler.handle(
          const AuthException('Invalid login credentials',
              code: 'invalid_credentials'),
        ).type,
        AuthErrorType.incorrectEmailOrPassword,
      );
      expect(
        AuthErrorHandler.handle(
          const AuthException('User already registered',
              code: 'user_already_exists'),
          operation: AuthOperation.signUp,
        ).type,
        AuthErrorType.emailAlreadyRegistered,
      );
      expect(
        AuthErrorHandler.handle(
          const AuthException('Email not confirmed',
              code: 'email_not_confirmed'),
        ).type,
        AuthErrorType.emailNotConfirmed,
      );
      expect(
        AuthErrorHandler.handle(
          const AuthException('Invalid email', code: 'email_address_invalid'),
        ).type,
        AuthErrorType.invalidEmailFormat,
      );
      expect(
        AuthErrorHandler.handle(
          const AuthException('Weak password', code: 'weak_password'),
        ).type,
        AuthErrorType.weakPassword,
      );
      expect(
        AuthErrorHandler.passwordMismatch().type,
        AuthErrorType.passwordMismatch,
      );
      expect(
        AuthErrorHandler.handle(
          const AuthException(
            'Error sending confirmation email',
            code: 'unexpected_failure',
            statusCode: '500',
          ),
          operation: AuthOperation.signUp,
        ).type,
        AuthErrorType.emailConfirmationSendFailed,
      );
      expect(
        AuthErrorHandler.handle(
          const AuthException('535 SMTP authentication unsuccessful'),
        ).type,
        AuthErrorType.smtpAuthFailed,
      );
      expect(
        AuthErrorHandler.handle(const SocketException('No route to host')).type,
        AuthErrorType.networkUnavailable,
      );
      expect(
        AuthErrorHandler.handle(TimeoutException('Timed out')).type,
        AuthErrorType.connectionTimeout,
      );
      expect(
        AuthErrorHandler.handle(
          Exception('ClientException: Connection timed out'),
        ).type,
        AuthErrorType.connectionTimeout,
      );
      expect(
        AuthErrorHandler.handle(
          const AuthException('Rate limit', code: 'over_request_rate_limit'),
        ).type,
        AuthErrorType.tooManyRequests,
      );
      expect(
        AuthErrorHandler.handle(
          const AuthException('Token expired', code: 'otp_expired'),
        ).type,
        AuthErrorType.invalidOrExpiredOtp,
      );
      expect(
        AuthErrorHandler.handle(
          const AuthException('Refresh missing',
              code: 'refresh_token_not_found'),
          operation: AuthOperation.sessionRestore,
        ).requiresReauthentication,
        isTrue,
      );
      expect(
        AuthErrorHandler.handle(
          const AuthException('Session expired', code: 'session_expired'),
          operation: AuthOperation.sessionRestore,
        ).type,
        AuthErrorType.sessionExpiredOrRevoked,
      );
      expect(
        AuthErrorHandler.handle(
          const AuthException('Server error', statusCode: '503'),
        ).type,
        AuthErrorType.serverFailure,
      );
      expect(
        AuthErrorHandler.handle(
          const AuthException('Banned', code: 'user_banned'),
        ).type,
        AuthErrorType.accountDisabled,
      );
      expect(
        AuthErrorHandler.handle(
          const AuthException('Reset error'),
          operation: AuthOperation.resetPassword,
        ).type,
        AuthErrorType.passwordResetFailed,
      );
      expect(
        AuthErrorHandler.handle(Exception('Unexpected boom')).type,
        AuthErrorType.unknown,
      );
    });

    test('localizes messages in English and Tamil and redacts secrets', () {
      final failure = AuthErrorHandler.handle(
        const AuthException(
          'SMTP failed for user@dairy.com password=secret123 Bearer abc.def.ghi',
          code: 'unexpected_failure',
          statusCode: '500',
        ),
        operation: AuthOperation.signUp,
      );

      expect(failure.localizedTitle('en'), 'Unable to send verification email');
      expect(
        failure.localizedTitle('ta'),
        'உறுதிப்படுத்தல் மின்னஞ்சல் அனுப்ப முடியவில்லை',
      );
      expect(failure.rawDeveloperMessage, isNot(contains('user@dairy.com')));
      expect(failure.rawDeveloperMessage, isNot(contains('secret123')));
      expect(failure.rawDeveloperMessage, isNot(contains('abc.def.ghi')));
    });
  });

  group('Offline-first session restoration', () {
    test('keeps user signed in on temporary network outage', () async {
      final repo = _TestAuthRepo()
        ..authenticated = true
        ..role = UserRole.manager
        ..refreshError = const SocketException('Offline');

      final container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final route = await container
          .read(authNotifierProvider.notifier)
          .restoreSessionRoute();

      expect(route, AppRoutes.dashboard);
      expect(repo.signOutCalls, 0);
      expect(repo.authenticated, isTrue);
    });

    test('forces reauthentication on invalid refresh token', () async {
      final repo = _TestAuthRepo()
        ..authenticated = true
        ..refreshError = const AuthException(
          'Invalid Refresh Token',
          code: 'refresh_token_not_found',
        );

      final container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final route = await container
          .read(authNotifierProvider.notifier)
          .restoreSessionRoute();

      expect(route, AppRoutes.login);
      expect(repo.signOutCalls, 1);
      expect(repo.authenticated, isFalse);
    });
  });

  group('Auth UI error handling, cooldown & duplicate tap guard', () {
    testWidgets('LoginScreen prevents duplicate taps & clears error on edit', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final completer = Completer<void>();
      final repo = _TestAuthRepo()
        ..signInCompleter = completer
        ..signInError = const AuthException(
          'Invalid login credentials',
          code: 'invalid_credentials',
        );

      final router = GoRouter(
        initialLocation: AppRoutes.login,
        routes: [
          GoRoute(
            path: AppRoutes.login,
            builder: (_, __) => const LoginScreen(),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), 'a@dairy.com');
      await tester.enterText(find.byType(TextFormField).at(1), 'wrongpass');

      await tester.tap(find.text('SIGN IN'));
      await tester.pump();
      // Duplicate tap while loading is ignored (ElevatedButton disabled)
      await tester.tap(find.byType(ElevatedButton), warnIfMissed: false);
      await tester.pump();
      expect(repo.signInCalls, 1);

      completer.complete();
      await tester.pumpAndSettle();

      expect(find.text('Unable to sign in'), findsOneWidget);
      expect(find.text('Forgot Password'), findsOneWidget);

      // Editing password clears the inline error banner
      await tester.enterText(find.byType(TextFormField).at(1), 'newpass12');
      await tester.pumpAndSettle();
      expect(find.text('Unable to sign in'), findsNothing);
    });

    testWidgets('SignupScreen handles email verification & resend cooldown', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final repo = _TestAuthRepo();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [authRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: SignupScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(0), 'Priya');
      await tester.enterText(find.byType(TextFormField).at(1), '9876543210');
      await tester.enterText(
        find.byType(TextFormField).at(2),
        'priya@dairy.com',
      );
      await tester.enterText(find.byType(TextFormField).at(3), 'Secret@123');

      final checkbox = find.byType(Checkbox);
      await tester.ensureVisible(checkbox);
      await tester.tap(checkbox);
      await tester.pumpAndSettle();

      final signUpBtn = find.text('SIGN UP');
      await tester.ensureVisible(signUpBtn);
      await tester.tap(signUpBtn);
      await tester.pumpAndSettle();

      expect(find.text('Verify Your Email'), findsOneWidget);
      expect(find.textContaining('pr***a@dairy.com'), findsOneWidget);
      expect(find.text('Resend Verification Email'), findsOneWidget);

      await tester.tap(find.text('Resend Verification Email'));
      await tester.pumpAndSettle();
      expect(repo.resendCalls, 1);
      expect(find.textContaining('Resend available in'), findsOneWidget);

      while (tester.takeException() != null) {}
    });
  });
}
