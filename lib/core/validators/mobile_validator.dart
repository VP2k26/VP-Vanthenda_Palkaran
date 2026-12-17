import 'package:flutter/services.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';

import 'input_normalizer.dart';
import 'validation_result.dart';

/// Centralized, offline-compatible, country-aware mobile number validator.
///
/// Defaults to India (`+91` / [IsoCode.IN]) and normalizes valid numbers to
/// E.164 format (e.g. `+919876543210`).
class AppMobileValidator {
  const AppMobileValidator._();

  static final RegExp _alphaRegex = RegExp(r'[a-zA-Z]');
  static final RegExp _allowedCharsRegex = RegExp(r'^[+\d\s\-\(\)\.]+$');

  /// Validates [rawInput] and returns a [ValidationResult] with the E.164
  /// normalized phone number on success.
  static ValidationResult validate(
    String? rawInput, {
    bool isRequired = true,
    bool requireMobileType = true,
    bool allowInternational = true,
    IsoCode defaultCountry = IsoCode.IN,
  }) {
    final trimmed = (rawInput ?? '').trim();
    if (trimmed.isEmpty) {
      if (!isRequired) {
        return const ValidationResult.valid(normalizedValue: '');
      }
      return const ValidationResult.invalid(errorKey: 'val_mobile_required');
    }

    if (_alphaRegex.hasMatch(trimmed) || !_allowedCharsRegex.hasMatch(trimmed)) {
      return const ValidationResult.invalid(errorKey: 'val_mobile_invalid_chars');
    }

    final cleaned = InputNormalizer.stripPhoneSeparators(trimmed);
    if (cleaned.isEmpty) {
      return isRequired
          ? const ValidationResult.invalid(errorKey: 'val_mobile_required')
          : const ValidationResult.valid(normalizedValue: '');
    }

    // Reject '+' anywhere other than index 0 or duplicate '+' signs.
    if (cleaned.indexOf('+', 1) != -1 || cleaned == '+') {
      return const ValidationResult.invalid(
        errorKey: 'val_mobile_invalid_country',
      );
    }

    final hasPlus = cleaned.startsWith('+');
    final digitsOnly = hasPlus ? cleaned.substring(1) : cleaned;

    if (digitsOnly.isEmpty) {
      return const ValidationResult.invalid(
        errorKey: 'val_mobile_invalid_country',
      );
    }

    // Reject obvious malformed country codes starting with +0.
    if (hasPlus && digitsOnly.startsWith('0')) {
      return const ValidationResult.invalid(
        errorKey: 'val_mobile_invalid_country',
      );
    }

    // Detect duplicate Indian country code like +91919876543210 or 919876543210
    // when entered as a local 12-digit number without '+'.
    if (!hasPlus &&
        defaultCountry == IsoCode.IN &&
        digitsOnly.length == 12 &&
        digitsOnly.startsWith('91')) {
      return const ValidationResult.invalid(
        errorKey: 'val_mobile_invalid_country',
      );
    }
    if (hasPlus &&
        digitsOnly.startsWith('91') &&
        digitsOnly.length > 12) {
      return ValidationResult.invalid(
        errorKey: digitsOnly.startsWith('9191')
            ? 'val_mobile_invalid_country'
            : 'val_mobile_too_long',
      );
    }

    try {
      final parsed = PhoneNumber.parse(
        cleaned,
        callerCountry: defaultCountry,
      );

      if (!allowInternational && parsed.isoCode != defaultCountry) {
        return const ValidationResult.invalid(
          errorKey: 'val_mobile_invalid_country',
        );
      }

      if (requireMobileType) {
        if (parsed.isValid(type: PhoneNumberType.mobile)) {
          return ValidationResult.valid(normalizedValue: parsed.international);
        }
        // Distinguish landline from invalid mobile when possible.
        if (parsed.isValid(type: PhoneNumberType.fixedLine)) {
          return const ValidationResult.invalid(
            errorKey: 'val_mobile_landline_not_allowed',
          );
        }
      } else if (parsed.isValid()) {
        return ValidationResult.valid(normalizedValue: parsed.international);
      }

      // Provide specific actionable feedback for Indian & general numbers.
      final nsn = parsed.nsn;
      if (parsed.isoCode == IsoCode.IN) {
        if (nsn.length < 10) {
          return const ValidationResult.invalid(
            errorKey: 'val_mobile_incomplete',
          );
        }
        if (nsn.length > 10) {
          return const ValidationResult.invalid(
            errorKey: 'val_mobile_too_long',
          );
        }
        return const ValidationResult.invalid(
          errorKey: 'val_mobile_invalid_indian',
        );
      }

      if (hasPlus && parsed.countryCode.isEmpty) {
        return const ValidationResult.invalid(
          errorKey: 'val_mobile_invalid_country',
        );
      }
      if (nsn.length < 7) {
        return const ValidationResult.invalid(
          errorKey: 'val_mobile_incomplete',
        );
      }
      if (nsn.length > 15) {
        return const ValidationResult.invalid(
          errorKey: 'val_mobile_too_long',
        );
      }

      return const ValidationResult.invalid(
        errorKey: 'val_mobile_invalid_country',
      );
    } on PhoneNumberException catch (e) {
      if (e.code == Code.invalidIsoCode) {
        return const ValidationResult.invalid(
          errorKey: 'val_mobile_invalid_country',
        );
      }
      if (e.code == Code.notFound || e.code == Code.invalid) {
        return const ValidationResult.invalid(
          errorKey: 'val_mobile_invalid',
        );
      }
      return const ValidationResult.invalid(errorKey: 'val_mobile_invalid');
    } catch (_) {
      return const ValidationResult.invalid(errorKey: 'val_mobile_invalid');
    }
  }

  /// Convenience helper for Flutter `TextFormField.validator`.
  static String? formValidator(
    String? value,
    String languageCode, {
    bool isRequired = true,
    bool requireMobileType = true,
    bool allowInternational = true,
  }) {
    final res = validate(
      value,
      isRequired: isRequired,
      requireMobileType: requireMobileType,
      allowInternational: allowInternational,
    );
    return res.isValid ? null : res.localizedError(languageCode);
  }

  /// Returns E.164 string if valid, or null if invalid/empty.
  static String? normalizeToE164(
    String? rawInput, {
    bool requireMobileType = true,
    bool allowInternational = true,
  }) {
    final res = validate(
      rawInput,
      isRequired: true,
      requireMobileType: requireMobileType,
      allowInternational: allowInternational,
    );
    return res.isValid ? res.normalizedValue : null;
  }
}

/// Input formatter for mobile number fields that allows digits, `+`, and
/// standard separators (`space`, `-`, `(`, `)`) without silently truncating
/// pasted numbers so invalid formats are surfaced clearly via validation.
class MobileInputFormatter extends TextInputFormatter {
  const MobileInputFormatter();

  static final RegExp _permitted = RegExp(r'[+\d\s\-\(\)]');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final filtered = newValue.text
        .split('')
        .where((ch) => _permitted.hasMatch(ch))
        .join();
    if (filtered == newValue.text) return newValue;
    return TextEditingValue(
      text: filtered,
      selection: TextSelection.collapsed(offset: filtered.length),
    );
  }
}
