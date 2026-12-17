import 'package:email_validator/email_validator.dart' as ev;

import 'email_typo_detector.dart';
import 'input_normalizer.dart';
import 'validation_result.dart';

/// Centralized, offline-compatible email validator.
class AppEmailValidator {
  const AppEmailValidator._();

  static final RegExp _whitespaceRegex = RegExp(r'\s');

  /// Validates [rawInput] and returns a [ValidationResult] containing the
  /// normalized email (`trimmed` + lowercase domain) and optional domain typo
  /// suggestion.
  static ValidationResult validate(
    String? rawInput, {
    bool isRequired = true,
  }) {
    final trimmed = (rawInput ?? '').trim();
    if (trimmed.isEmpty) {
      if (!isRequired) {
        return const ValidationResult.valid(normalizedValue: '');
      }
      return const ValidationResult.invalid(errorKey: 'val_email_required');
    }

    if (_whitespaceRegex.hasMatch(trimmed)) {
      return const ValidationResult.invalid(errorKey: 'val_email_whitespace');
    }

    if (trimmed.contains('..')) {
      return const ValidationResult.invalid(
        errorKey: 'val_email_consecutive_dots',
      );
    }

    final normalized = InputNormalizer.normalizeEmail(trimmed);
    final atIndex = normalized.indexOf('@');
    if (atIndex <= 0 ||
        atIndex == normalized.length - 1 ||
        normalized.indexOf('@', atIndex + 1) != -1) {
      return const ValidationResult.invalid(errorKey: 'val_email_invalid');
    }

    final domain = normalized.substring(atIndex + 1);
    if (!domain.contains('.') ||
        domain.startsWith('.') ||
        domain.endsWith('.')) {
      return const ValidationResult.invalid(errorKey: 'val_email_invalid');
    }

    // Use email_validator for RFC-compliant syntax validation (supports +,
    // subdomains, .co.in, and custom business domains).
    if (!ev.EmailValidator.validate(normalized)) {
      return const ValidationResult.invalid(errorKey: 'val_email_invalid');
    }

    final suggestion = EmailTypoDetector.suggest(normalized);
    return ValidationResult.valid(
      normalizedValue: normalized,
      suggestedValue: suggestion,
    );
  }

  /// Convenience helper for Flutter `TextFormField.validator`.
  static String? formValidator(
    String? value,
    String languageCode, {
    bool isRequired = true,
  }) {
    final res = validate(value, isRequired: isRequired);
    return res.isValid ? null : res.localizedError(languageCode);
  }
}
