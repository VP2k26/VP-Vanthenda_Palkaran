import '../localization/app_localizations.dart';

/// Typed classification for all authentication failure scenarios.
enum AuthErrorType {
  invalidCredentials,
  incorrectEmailOrPassword,
  emailAlreadyRegistered,
  emailNotConfirmed,
  invalidEmailFormat,
  weakPassword,
  passwordMismatch,
  emailConfirmationSendFailed,
  smtpAuthFailed,
  networkUnavailable,
  connectionTimeout,
  tooManyRequests,
  invalidOrExpiredOtp,
  expiredVerificationLink,
  invalidRefreshToken,
  sessionExpiredOrRevoked,
  serverFailure,
  accountDisabled,
  passwordResetFailed,
  unknown,
}

/// Recovery action suggested to the user in the inline error banner.
enum AuthRecoveryAction {
  none,
  forgotPassword,
  resendVerification,
  retry,
  signIn,
  tryAgain,
}

/// Auth operation context used to disambiguate errors cleanly.
enum AuthOperation {
  signIn,
  signUp,
  resendVerification,
  resetPassword,
  updatePassword,
  otpSend,
  otpVerify,
  sessionRestore,
  signOut,
}

/// Immutable, user-friendly authentication failure with localized keys
/// and sanitized technical metadata for developer diagnostics.
class AuthFailure implements Exception {
  final AuthErrorType type;
  final String titleKey;
  final String messageKey;
  final String? actionLabelKey;
  final AuthRecoveryAction recoveryAction;
  final bool requiresReauthentication;
  final bool isOfflineError;
  final String? technicalCode;
  final int? statusCode;
  final String? rawDeveloperMessage;

  const AuthFailure({
    required this.type,
    required this.titleKey,
    required this.messageKey,
    this.actionLabelKey,
    this.recoveryAction = AuthRecoveryAction.none,
    this.requiresReauthentication = false,
    this.isOfflineError = false,
    this.technicalCode,
    this.statusCode,
    this.rawDeveloperMessage,
  });

  String localizedTitle(String languageCode) =>
      AppLocalizations.tr(languageCode, titleKey);

  String localizedMessage(String languageCode) =>
      AppLocalizations.tr(languageCode, messageKey);

  String? localizedActionLabel(String languageCode) =>
      actionLabelKey == null ? null : AppLocalizations.tr(languageCode, actionLabelKey!);

  @override
  String toString() =>
      'AuthFailure(type: $type, code: $technicalCode, status: $statusCode)';
}
