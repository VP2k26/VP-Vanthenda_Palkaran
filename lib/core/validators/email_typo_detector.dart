/// Conservative offline email domain typo detector.
///
/// Only suggests corrections for well-known public email domains with
/// unambiguous typing mistakes. Uncommon or custom business domains are
/// left untouched.
class EmailTypoDetector {
  const EmailTypoDetector._();

  static const Map<String, String> _commonDomainTypos = {
    // Gmail
    'gmail.co': 'gmail.com',
    'gmail.con': 'gmail.com',
    'gmail.cm': 'gmail.com',
    'gmail.om': 'gmail.com',
    'gmail.cim': 'gmail.com',
    'gmail.comm': 'gmail.com',
    'gmial.com': 'gmail.com',
    'gamil.com': 'gmail.com',
    'gmaill.com': 'gmail.com',
    'gmai.com': 'gmail.com',
    'gnail.com': 'gmail.com',
    'gmal.com': 'gmail.com',
    'gmil.com': 'gmail.com',
    'gimail.com': 'gmail.com',
    'gmaik.com': 'gmail.com',
    // Yahoo
    'yahoo.con': 'yahoo.com',
    'yahoo.co': 'yahoo.com',
    'yahoo.cm': 'yahoo.com',
    'yaho.com': 'yahoo.com',
    'yhaoo.com': 'yahoo.com',
    'yahooo.com': 'yahoo.com',
    // Outlook
    'outlok.com': 'outlook.com',
    'outlook.con': 'outlook.com',
    'outlook.co': 'outlook.com',
    'outllok.com': 'outlook.com',
    'outloo.com': 'outlook.com',
    // Hotmail
    'hotmial.com': 'hotmail.com',
    'hotmail.con': 'hotmail.com',
    'hotmail.co': 'hotmail.com',
    'hotmai.com': 'hotmail.com',
    'hotmal.com': 'hotmail.com',
    // iCloud
    'icloud.con': 'icloud.com',
    'icoud.com': 'icloud.com',
    'iclod.com': 'icloud.com',
    // Rediffmail (common in India)
    'rediffmail.con': 'rediffmail.com',
    'redifmail.com': 'rediffmail.com',
    // Proton
    'protonmail.con': 'protonmail.com',
    'proton.con': 'proton.me',
  };

  /// Returns a suggested corrected email if [normalizedEmail] has a known
  /// domain typo, or `null` if no suggestion applies.
  static String? suggest(String normalizedEmail) {
    final atIndex = normalizedEmail.indexOf('@');
    if (atIndex <= 0 || atIndex == normalizedEmail.length - 1) return null;

    final local = normalizedEmail.substring(0, atIndex);
    final domain = normalizedEmail.substring(atIndex + 1).toLowerCase();

    final correctedDomain = _commonDomainTypos[domain];
    if (correctedDomain == null || correctedDomain == domain) {
      return null;
    }
    return '$local@$correctedDomain';
  }
}

/// Tracks typo suggestion and dismissal state for a single email input field.
///
/// - Resets dismissal when the normalized email changes.
/// - Does not repeatedly show a dismissed suggestion for the same address.
/// - Signals [hasUnacknowledgedSuggestion] to block accidental submission.
class EmailTypoTracker {
  String? _dismissedForNormalizedEmail;
  String? _activeSuggestion;
  String? _checkedNormalizedEmail;
  bool requiresAcknowledgement = false;

  String? get activeSuggestion => _activeSuggestion;

  bool get hasUnacknowledgedSuggestion => _activeSuggestion != null;

  /// Evaluates [rawEmail] and returns the active suggestion (or null if none
  /// or already dismissed for this exact normalized email).
  String? evaluate(String rawEmail) {
    final trimmed = rawEmail.trim();
    if (trimmed.isEmpty) {
      reset();
      return null;
    }

    final atIdx = trimmed.indexOf('@');
    final normalized = (atIdx > 0 && atIdx < trimmed.length - 1)
        ? '${trimmed.substring(0, atIdx)}@${trimmed.substring(atIdx + 1).toLowerCase()}'
        : trimmed;
    final comparisonKey = normalized.toLowerCase();

    if (comparisonKey != _checkedNormalizedEmail) {
      requiresAcknowledgement = false;
      if (_dismissedForNormalizedEmail != comparisonKey) {
        _dismissedForNormalizedEmail = null;
      }
      _checkedNormalizedEmail = comparisonKey;
    }

    if (_dismissedForNormalizedEmail == comparisonKey) {
      _activeSuggestion = null;
      return null;
    }

    _activeSuggestion = EmailTypoDetector.suggest(normalized);
    return _activeSuggestion;
  }

  /// Marks the current email's suggestion as dismissed ("Keep original").
  void dismissCurrent(String rawEmail) {
    final trimmed = rawEmail.trim();
    final atIdx = trimmed.indexOf('@');
    final normalized = (atIdx > 0 && atIdx < trimmed.length - 1)
        ? '${trimmed.substring(0, atIdx)}@${trimmed.substring(atIdx + 1).toLowerCase()}'
        : trimmed;
    _dismissedForNormalizedEmail = normalized.toLowerCase();
    _activeSuggestion = null;
    requiresAcknowledgement = false;
  }

  void reset() {
    _dismissedForNormalizedEmail = null;
    _activeSuggestion = null;
    _checkedNormalizedEmail = null;
    requiresAcknowledgement = false;
  }
}
