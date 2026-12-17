/// Pure offline input normalization and masking utilities.
class InputNormalizer {
  const InputNormalizer._();

  /// Trims leading/trailing whitespace and lowercases the domain portion.
  static String normalizeEmail(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final atIndex = trimmed.indexOf('@');
    if (atIndex <= 0 || atIndex == trimmed.length - 1) {
      return trimmed;
    }
    // Only normalize domain if there is a single '@'
    if (trimmed.indexOf('@', atIndex + 1) != -1) {
      return trimmed;
    }
    final local = trimmed.substring(0, atIndex);
    final domain = trimmed.substring(atIndex + 1).toLowerCase();
    return '$local@$domain';
  }

  /// Removes common visual separators (spaces, hyphens, parentheses, dots)
  /// from a phone input while preserving '+' and any non-separator characters
  /// so validators can explicitly reject alphabetic or malformed inputs.
  static String stripPhoneSeparators(String raw) {
    return raw.trim().replaceAll(RegExp(r'[\s\-\(\)\.]+'), '');
  }

  /// Masks an email address for display on verification screens.
  /// Example: `srimaan@gmail.com` -> `sr***n@gmail.com`
  static String maskEmail(String email) {
    final normalized = normalizeEmail(email);
    final atIndex = normalized.indexOf('@');
    if (atIndex <= 0) return normalized;

    final local = normalized.substring(0, atIndex);
    final domain = normalized.substring(atIndex);

    if (local.length <= 1) {
      return '*$domain';
    }
    if (local.length == 2) {
      return '${local[0]}*$domain';
    }
    if (local.length <= 4) {
      return '${local[0]}***${local[local.length - 1]}$domain';
    }
    return '${local.substring(0, 2)}***${local[local.length - 1]}$domain';
  }
}
