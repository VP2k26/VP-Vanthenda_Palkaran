import '../localization/app_localizations.dart';

/// Standardized validation output for centralized form and service validators.
class ValidationResult {
  const ValidationResult({
    required this.isValid,
    this.normalizedValue,
    this.errorKey,
    this.suggestedValue,
  });

  const ValidationResult.valid({
    required String normalizedValue,
    String? suggestedValue,
  }) : this(
          isValid: true,
          normalizedValue: normalizedValue,
          suggestedValue: suggestedValue,
        );

  const ValidationResult.invalid({
    required String errorKey,
  }) : this(
          isValid: false,
          errorKey: errorKey,
        );

  final bool isValid;
  final String? normalizedValue;
  final String? errorKey;
  final String? suggestedValue;

  bool get hasSuggestion =>
      suggestedValue != null && suggestedValue!.isNotEmpty;

  String? localizedError(String languageCode) {
    if (errorKey == null) return null;
    return AppLocalizations.tr(languageCode, errorKey!);
  }
}
