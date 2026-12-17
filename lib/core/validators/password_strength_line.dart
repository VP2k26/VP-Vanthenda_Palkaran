import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../localization/app_localizations.dart';
import 'password_validator.dart';

/// Compact single-line password strength bar + rule hint shown below password
/// input on signup without adding a heavy container box.
class PasswordStrengthLine extends StatelessWidget {
  const PasswordStrengthLine({
    super.key,
    required this.password,
    required this.languageCode,
  });

  final String password;
  final String languageCode;

  @override
  Widget build(BuildContext context) {
    if (password.isEmpty) return const SizedBox.shrink();

    final result = AppPasswordValidator.validate(password);
    final Color barColor;
    final String strengthLabel;
    final double progress;

    switch (result.strength) {
      case PasswordStrength.strong:
        barColor = const Color(0xFF2E7D32);
        strengthLabel = AppLocalizations.tr(
          languageCode,
          'val_pwd_strength_strong',
        );
        progress = 1.0;
        break;
      case PasswordStrength.medium:
        barColor = const Color(0xFFD97706);
        strengthLabel = AppLocalizations.tr(
          languageCode,
          'val_pwd_strength_medium',
        );
        progress = 0.66;
        break;
      case PasswordStrength.weak:
      case PasswordStrength.empty:
        barColor = const Color(0xFFC62828);
        strengthLabel = AppLocalizations.tr(
          languageCode,
          'val_pwd_strength_weak',
        );
        progress = (result.score / 4).clamp(0.2, 0.5);
        break;
    }

    final hint = AppLocalizations.tr(languageCode, 'val_pwd_hint');

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 4,
                    backgroundColor: const Color(0xFFE5DEC9),
                    valueColor: AlwaysStoppedAnimation<Color>(barColor),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                strengthLabel,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: barColor,
                ),
              ),
            ],
          ),
          if (!result.isValid)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                hint,
                style: GoogleFonts.inter(
                  fontSize: 10.5,
                  color: const Color(0xFF7C5329),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
