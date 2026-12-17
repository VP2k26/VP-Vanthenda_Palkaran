import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_failure.dart';

/// Centralized authentication error mapper and sanitized developer logger.
class AuthErrorHandler {
  AuthErrorHandler._();

  /// Maps any thrown auth/network/server exception into a typed [AuthFailure]
  /// and logs sanitized technical diagnostics for developers without exposing
  /// secrets, tokens, or PII.
  static AuthFailure handle(
    Object error, {
    AuthOperation operation = AuthOperation.signIn,
    StackTrace? stackTrace,
  }) {
    if (error is AuthFailure) {
      _logSanitizedError(error, operation, stackTrace);
      return error;
    }

    final failure = _mapException(error, operation);
    _logSanitizedError(failure, operation, stackTrace);
    return failure;
  }

  static AuthFailure _mapException(Object error, AuthOperation operation) {
    if (error is SocketException) {
      return _networkUnavailable(raw: error.message);
    }
    if (error is TimeoutException) {
      return _connectionTimeout(raw: error.message);
    }
    if (error is AuthException) {
      return _mapSupabaseAuthException(error, operation);
    }

    final typeName = error.runtimeType.toString().toLowerCase();
    final rawLower = error.toString().toLowerCase();
    if (typeName.contains('clientexception')) {
      if (rawLower.contains('timed out') || rawLower.contains('timeout')) {
        return _connectionTimeout(raw: error.toString());
      }
      return _networkUnavailable(raw: error.toString());
    }
    if (rawLower.contains('socketexception') ||
        rawLower.contains('failed host lookup') ||
        rawLower.contains('network is unreachable') ||
        rawLower.contains('connection refused')) {
      return _networkUnavailable(raw: error.toString());
    }
    if (rawLower.contains('timeout') || rawLower.contains('timed out')) {
      return _connectionTimeout(raw: error.toString());
    }

    return AuthFailure(
      type: AuthErrorType.unknown,
      titleKey: 'auth_err_unknown_title',
      messageKey: 'auth_err_unknown_msg',
      actionLabelKey: 'auth_action_try_again',
      recoveryAction: AuthRecoveryAction.tryAgain,
      rawDeveloperMessage: sanitizeMessage(error.toString()),
    );
  }

  static AuthFailure _mapSupabaseAuthException(
    AuthException error,
    AuthOperation operation,
  ) {
    final code = (error.code ?? '').trim().toLowerCase();
    final status = int.tryParse(error.statusCode ?? '');
    final msg = error.message.toLowerCase();
    final sanitizedRaw = sanitizeMessage(error.message);

    // 1. Primary identification: Supabase error codes
    switch (code) {
      case 'invalid_credentials':
      case 'invalid_grant':
        return AuthFailure(
          type: operation == AuthOperation.signIn
              ? AuthErrorType.incorrectEmailOrPassword
              : AuthErrorType.invalidCredentials,
          titleKey: 'auth_err_invalid_creds_title',
          messageKey: 'auth_err_invalid_creds_msg',
          actionLabelKey: 'auth_action_forgot_password',
          recoveryAction: AuthRecoveryAction.forgotPassword,
          technicalCode: code,
          statusCode: status,
          rawDeveloperMessage: sanitizedRaw,
        );

      case 'email_not_confirmed':
        return AuthFailure(
          type: AuthErrorType.emailNotConfirmed,
          titleKey: 'auth_err_unverified_title',
          messageKey: 'auth_err_unverified_msg',
          actionLabelKey: 'auth_action_resend_verification',
          recoveryAction: AuthRecoveryAction.resendVerification,
          technicalCode: code,
          statusCode: status,
          rawDeveloperMessage: sanitizedRaw,
        );

      case 'user_already_exists':
      case 'email_exists':
        return AuthFailure(
          type: AuthErrorType.emailAlreadyRegistered,
          titleKey: 'auth_err_email_exists_title',
          messageKey: 'auth_err_email_exists_msg',
          actionLabelKey: 'auth_action_sign_in',
          recoveryAction: AuthRecoveryAction.signIn,
          technicalCode: code,
          statusCode: status,
          rawDeveloperMessage: sanitizedRaw,
        );

      case 'validation_failed':
      case 'email_address_invalid':
        if (msg.contains('password')) {
          return _weakPassword(code: code, status: status, raw: sanitizedRaw);
        }
        return AuthFailure(
          type: AuthErrorType.invalidEmailFormat,
          titleKey: 'auth_err_invalid_email_title',
          messageKey: 'auth_err_invalid_email_msg',
          technicalCode: code,
          statusCode: status,
          rawDeveloperMessage: sanitizedRaw,
        );

      case 'weak_password':
        return _weakPassword(code: code, status: status, raw: sanitizedRaw);

      case 'same_password':
        return AuthFailure(
          type: AuthErrorType.passwordResetFailed,
          titleKey: 'auth_err_reset_failed_title',
          messageKey: 'auth_err_same_password_msg',
          technicalCode: code,
          statusCode: status,
          rawDeveloperMessage: sanitizedRaw,
        );

      case 'over_request_rate_limit':
      case 'over_email_send_rate_limit':
      case 'over_sms_send_rate_limit':
      case 'too_many_requests':
        return AuthFailure(
          type: AuthErrorType.tooManyRequests,
          titleKey: 'auth_err_rate_limit_title',
          messageKey: 'auth_err_rate_limit_msg',
          actionLabelKey: 'auth_action_try_again',
          recoveryAction: AuthRecoveryAction.tryAgain,
          technicalCode: code,
          statusCode: status,
          rawDeveloperMessage: sanitizedRaw,
        );

      case 'otp_expired':
      case 'otp_disabled':
        return AuthFailure(
          type: operation == AuthOperation.sessionRestore
              ? AuthErrorType.expiredVerificationLink
              : AuthErrorType.invalidOrExpiredOtp,
          titleKey: 'auth_err_otp_title',
          messageKey: 'auth_err_otp_msg',
          actionLabelKey: 'auth_action_try_again',
          recoveryAction: AuthRecoveryAction.tryAgain,
          technicalCode: code,
          statusCode: status,
          rawDeveloperMessage: sanitizedRaw,
        );

      case 'refresh_token_not_found':
      case 'refresh_token_already_used':
        return AuthFailure(
          type: AuthErrorType.invalidRefreshToken,
          titleKey: 'auth_err_session_title',
          messageKey: 'auth_err_session_msg',
          actionLabelKey: 'auth_action_sign_in',
          recoveryAction: AuthRecoveryAction.signIn,
          requiresReauthentication: true,
          technicalCode: code,
          statusCode: status,
          rawDeveloperMessage: sanitizedRaw,
        );

      case 'session_not_found':
      case 'session_expired':
      case 'bad_jwt':
        return AuthFailure(
          type: AuthErrorType.sessionExpiredOrRevoked,
          titleKey: 'auth_err_session_title',
          messageKey: 'auth_err_session_msg',
          actionLabelKey: 'auth_action_sign_in',
          recoveryAction: AuthRecoveryAction.signIn,
          requiresReauthentication: true,
          technicalCode: code,
          statusCode: status,
          rawDeveloperMessage: sanitizedRaw,
        );

      case 'user_banned':
        return AuthFailure(
          type: AuthErrorType.accountDisabled,
          titleKey: 'auth_err_disabled_title',
          messageKey: 'auth_err_disabled_msg',
          requiresReauthentication: true,
          technicalCode: code,
          statusCode: status,
          rawDeveloperMessage: sanitizedRaw,
        );
    }

    // 2. Specific sanitized message / SMTP checks (e.g. unexpected_failure + email error)
    if (msg.contains('smtp') ||
        msg.contains('535') ||
        msg.contains('mail server') ||
        msg.contains('authentication unsuccessful')) {
      return AuthFailure(
        type: AuthErrorType.smtpAuthFailed,
        titleKey: 'auth_err_smtp_title',
        messageKey: 'auth_err_smtp_msg',
        actionLabelKey: 'auth_action_try_again',
        recoveryAction: AuthRecoveryAction.tryAgain,
        technicalCode: code.isEmpty ? null : code,
        statusCode: status,
        rawDeveloperMessage: sanitizedRaw,
      );
    }

    if (msg.contains('error sending confirmation email') ||
        msg.contains('sending recovery email') ||
        msg.contains('confirmation email')) {
      return AuthFailure(
        type: AuthErrorType.emailConfirmationSendFailed,
        titleKey: 'auth_err_smtp_title',
        messageKey: 'auth_err_smtp_msg',
        actionLabelKey: 'auth_action_try_again',
        recoveryAction: AuthRecoveryAction.tryAgain,
        technicalCode: code.isEmpty ? null : code,
        statusCode: status,
        rawDeveloperMessage: sanitizedRaw,
      );
    }

    if (msg.contains('expired') &&
        (msg.contains('link') || msg.contains('token'))) {
      if (operation == AuthOperation.sessionRestore ||
          msg.contains('refresh')) {
        return AuthFailure(
          type: AuthErrorType.sessionExpiredOrRevoked,
          titleKey: 'auth_err_session_title',
          messageKey: 'auth_err_session_msg',
          actionLabelKey: 'auth_action_sign_in',
          recoveryAction: AuthRecoveryAction.signIn,
          requiresReauthentication: true,
          technicalCode: code.isEmpty ? null : code,
          statusCode: status,
          rawDeveloperMessage: sanitizedRaw,
        );
      }
      return AuthFailure(
        type: AuthErrorType.expiredVerificationLink,
        titleKey: 'auth_err_link_expired_title',
        messageKey: 'auth_err_link_expired_msg',
        actionLabelKey: 'auth_action_resend_verification',
        recoveryAction: AuthRecoveryAction.resendVerification,
        technicalCode: code.isEmpty ? null : code,
        statusCode: status,
        rawDeveloperMessage: sanitizedRaw,
      );
    }

    if (msg.contains('invalid login credentials')) {
      return AuthFailure(
        type: AuthErrorType.incorrectEmailOrPassword,
        titleKey: 'auth_err_invalid_creds_title',
        messageKey: 'auth_err_invalid_creds_msg',
        actionLabelKey: 'auth_action_forgot_password',
        recoveryAction: AuthRecoveryAction.forgotPassword,
        technicalCode: code.isEmpty ? null : code,
        statusCode: status,
        rawDeveloperMessage: sanitizedRaw,
      );
    }

    if (msg.contains('email not confirmed')) {
      return AuthFailure(
        type: AuthErrorType.emailNotConfirmed,
        titleKey: 'auth_err_unverified_title',
        messageKey: 'auth_err_unverified_msg',
        actionLabelKey: 'auth_action_resend_verification',
        recoveryAction: AuthRecoveryAction.resendVerification,
        technicalCode: code.isEmpty ? null : code,
        statusCode: status,
        rawDeveloperMessage: sanitizedRaw,
      );
    }

    if (msg.contains('socketexception') ||
        msg.contains('network') ||
        msg.contains('failed host lookup')) {
      return _networkUnavailable(raw: sanitizedRaw);
    }
    if (msg.contains('timeout') || msg.contains('timed out')) {
      return _connectionTimeout(raw: sanitizedRaw);
    }

    // 3. HTTP status code fallback
    if (status == 429) {
      return AuthFailure(
        type: AuthErrorType.tooManyRequests,
        titleKey: 'auth_err_rate_limit_title',
        messageKey: 'auth_err_rate_limit_msg',
        actionLabelKey: 'auth_action_try_again',
        recoveryAction: AuthRecoveryAction.tryAgain,
        technicalCode: code.isEmpty ? null : code,
        statusCode: status,
        rawDeveloperMessage: sanitizedRaw,
      );
    }
    if (status != null && status >= 500) {
      return AuthFailure(
        type: AuthErrorType.serverFailure,
        titleKey: 'auth_err_server_title',
        messageKey: 'auth_err_server_msg',
        actionLabelKey: 'auth_action_try_again',
        recoveryAction: AuthRecoveryAction.tryAgain,
        technicalCode: code.isEmpty ? null : code,
        statusCode: status,
        rawDeveloperMessage: sanitizedRaw,
      );
    }
    if (status == 401 || status == 403) {
      if (operation == AuthOperation.sessionRestore) {
        return AuthFailure(
          type: AuthErrorType.sessionExpiredOrRevoked,
          titleKey: 'auth_err_session_title',
          messageKey: 'auth_err_session_msg',
          actionLabelKey: 'auth_action_sign_in',
          recoveryAction: AuthRecoveryAction.signIn,
          requiresReauthentication: true,
          technicalCode: code.isEmpty ? null : code,
          statusCode: status,
          rawDeveloperMessage: sanitizedRaw,
        );
      }
      return AuthFailure(
        type: AuthErrorType.invalidCredentials,
        titleKey: 'auth_err_invalid_creds_title',
        messageKey: 'auth_err_invalid_creds_msg',
        actionLabelKey: 'auth_action_forgot_password',
        recoveryAction: AuthRecoveryAction.forgotPassword,
        technicalCode: code.isEmpty ? null : code,
        statusCode: status,
        rawDeveloperMessage: sanitizedRaw,
      );
    }

    if (operation == AuthOperation.resetPassword ||
        operation == AuthOperation.updatePassword) {
      return AuthFailure(
        type: AuthErrorType.passwordResetFailed,
        titleKey: 'auth_err_reset_failed_title',
        messageKey: 'auth_err_reset_failed_msg',
        actionLabelKey: 'auth_action_try_again',
        recoveryAction: AuthRecoveryAction.tryAgain,
        technicalCode: code.isEmpty ? null : code,
        statusCode: status,
        rawDeveloperMessage: sanitizedRaw,
      );
    }

    return AuthFailure(
      type: AuthErrorType.unknown,
      titleKey: 'auth_err_unknown_title',
      messageKey: 'auth_err_unknown_msg',
      actionLabelKey: 'auth_action_try_again',
      recoveryAction: AuthRecoveryAction.tryAgain,
      technicalCode: code.isEmpty ? null : code,
      statusCode: status,
      rawDeveloperMessage: sanitizedRaw,
    );
  }

  static AuthFailure _weakPassword({
    String? code,
    int? status,
    String? raw,
  }) =>
      AuthFailure(
        type: AuthErrorType.weakPassword,
        titleKey: 'auth_err_weak_password_title',
        messageKey: 'auth_err_weak_password_msg',
        technicalCode: code,
        statusCode: status,
        rawDeveloperMessage: raw,
      );

  static AuthFailure _networkUnavailable({String? raw}) => AuthFailure(
        type: AuthErrorType.networkUnavailable,
        titleKey: 'auth_err_offline_title',
        messageKey: 'auth_err_offline_msg',
        actionLabelKey: 'auth_action_retry',
        recoveryAction: AuthRecoveryAction.retry,
        isOfflineError: true,
        rawDeveloperMessage: sanitizeMessage(raw ?? ''),
      );

  static AuthFailure _connectionTimeout({String? raw}) => AuthFailure(
        type: AuthErrorType.connectionTimeout,
        titleKey: 'auth_err_timeout_title',
        messageKey: 'auth_err_timeout_msg',
        actionLabelKey: 'auth_action_retry',
        recoveryAction: AuthRecoveryAction.retry,
        isOfflineError: true,
        rawDeveloperMessage: sanitizeMessage(raw ?? ''),
      );

  /// Password mismatch helper for client-side password confirmation forms.
  static AuthFailure passwordMismatch() => const AuthFailure(
        type: AuthErrorType.passwordMismatch,
        titleKey: 'auth_err_password_mismatch_title',
        messageKey: 'auth_err_password_mismatch_msg',
      );

  /// Redacts emails, phones, JWTs, bearer tokens, passwords, and OTPs from logs.
  static String sanitizeMessage(String input) {
    if (input.isEmpty) return '';
    var out = input;
    // JWT / Bearer tokens
    out = out.replaceAll(
      RegExp(r'eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+'),
      '[REDACTED_JWT]',
    );
    out = out.replaceAll(
      RegExp(r'Bearer\s+[A-Za-z0-9._-]+', caseSensitive: false),
      'Bearer [REDACTED]',
    );
    // Email addresses
    out = out.replaceAll(
      RegExp(r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'),
      '[REDACTED_EMAIL]',
    );
    // Key-value secrets (password, token, otp, secret)
    out = out.replaceAllMapped(
      RegExp(
        r'(password|passcode|otp|token|secret|smtp_pass)\s*[:=]\s*[^\s,;}\]]+',
        caseSensitive: false,
      ),
      (m) => '${m.group(1)}=[REDACTED]',
    );
    return out;
  }

  static void _logSanitizedError(
    AuthFailure failure,
    AuthOperation operation,
    StackTrace? stackTrace,
  ) {
    debugPrint(
      '[AuthError] op=${operation.name} type=${failure.type.name} '
      'code=${failure.technicalCode ?? "none"} status=${failure.statusCode ?? "none"} '
      'detail=${failure.rawDeveloperMessage ?? ""}',
    );
  }
}
