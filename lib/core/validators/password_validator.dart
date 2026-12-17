import '../localization/app_localizations.dart';

enum PasswordStrength {
  empty,
  weak,
  medium,
  strong,
}

/// Detailed result for centralized password validation and strength display.
class PasswordValidationResult {
  const PasswordValidationResult({
    required this.isValid,
    required this.strength,
    required this.hasMinLength,
    required this.hasUppercase,
    required this.hasNumber,
    required this.hasSpecialChar,
    required this.hasOnlyAllowedChars,
    this.errorKey,
  });

  final bool isValid;
  final PasswordStrength strength;
  final bool hasMinLength;
  final bool hasUppercase;
  final bool hasNumber;
  final bool hasSpecialChar;
  final bool hasOnlyAllowedChars;
  final String? errorKey;

  int get score {
    if (strength == PasswordStrength.empty) return 0;
    var count = 0;
    if (hasMinLength) count++;
    if (hasUppercase) count++;
    if (hasNumber) count++;
    if (hasSpecialChar) count++;
    return count;
  }

  String? localizedError(String languageCode) {
    if (errorKey == null) return null;
    return AppLocalizations.tr(languageCode, errorKey!);
  }
}

/// Centralized offline password validator for account creation.
///
/// Rules:
/// - Minimum 6 characters
/// - At least 1 uppercase letter (`A-Z`)
/// - At least 1 number (`0-9`)
/// - At least 1 allowed special character (`@`, `#`, `$`, `!`)
/// - Only letters, digits, and `@ # $ !` are permitted
class AppPasswordValidator {
  const AppPasswordValidator._();

  static final RegExp _uppercaseRegex = RegExp(r'[A-Z]');
  static final RegExp _numberRegex = RegExp(r'[0-9]');
  static final RegExp _allowedSpecialRegex = RegExp(r'[@#$!]');
  static final RegExp _allowedCharsOnlyRegex = RegExp(r'^[A-Za-z0-9@#$!]+$');

  static PasswordValidationResult validate(String? rawInput) {
    final value = rawInput ?? '';
    if (value.isEmpty) {
      return const PasswordValidationResult(
        isValid: false,
        strength: PasswordStrength.empty,
        hasMinLength: false,
        hasUppercase: false,
        hasNumber: false,
        hasSpecialChar: false,
        hasOnlyAllowedChars: true,
        errorKey: 'val_pwd_required',
      );
    }

    final hasMinLength = value.length >= 6;
    final hasUppercase = _uppercaseRegex.hasMatch(value);
    final hasNumber = _numberRegex.hasMatch(value);
    final hasSpecialChar = _allowedSpecialRegex.hasMatch(value);
    final hasOnlyAllowedChars = _allowedCharsOnlyRegex.hasMatch(value);

    String? errorKey;
    if (!hasOnlyAllowedChars) {
      errorKey = 'val_pwd_disallowed_chars';
    } else if (!hasMinLength) {
      errorKey = 'val_pwd_min_length';
    } else if (!hasUppercase) {
      errorKey = 'val_pwd_uppercase';
    } else if (!hasNumber) {
      errorKey = 'val_pwd_number';
    } else if (!hasSpecialChar) {
      errorKey = 'val_pwd_special';
    }

    var metCount = 0;
    if (hasMinLength) metCount++;
    if (hasUppercase) metCount++;
    if (hasNumber) metCount++;
    if (hasSpecialChar) metCount++;

    final PasswordStrength strength;
    if (errorKey == null) {
      strength = PasswordStrength.strong;
    } else if (hasOnlyAllowedChars && metCount >= 3) {
      strength = PasswordStrength.medium;
    } else {
      strength = PasswordStrength.weak;
    }

    return PasswordValidationResult(
      isValid: errorKey == null,
      strength: strength,
      hasMinLength: hasMinLength,
      hasUppercase: hasUppercase,
      hasNumber: hasNumber,
      hasSpecialChar: hasSpecialChar,
      hasOnlyAllowedChars: hasOnlyAllowedChars,
      errorKey: errorKey,
    );
  }

  static String? formValidator(String? value, String languageCode) {
    final res = validate(value);
    return res.isValid ? null : res.localizedError(languageCode);
  }
}
