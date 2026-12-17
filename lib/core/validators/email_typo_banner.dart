import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../localization/app_localizations.dart';

/// Compact inline suggestion line shown directly below an email field when a
/// conservative domain typo is detected (e.g. `gmial.com` -> `gmail.com`).
class EmailTypoSuggestionBanner extends StatelessWidget {
  const EmailTypoSuggestionBanner({
    super.key,
    required this.suggestedEmail,
    required this.languageCode,
    required this.onUseSuggested,
    required this.onKeepOriginal,
    this.requiresAcknowledgement = false,
  });

  final String suggestedEmail;
  final String languageCode;
  final VoidCallback onUseSuggested;
  final VoidCallback onKeepOriginal;
  final bool requiresAcknowledgement;

  @override
  Widget build(BuildContext context) {
    final didYouMean = AppLocalizations.tr(languageCode, 'val_email_did_you_mean');
    final useLabel = AppLocalizations.tr(languageCode, 'val_email_use_suggested');
    final keepLabel = AppLocalizations.tr(languageCode, 'val_email_keep_original');
    final confirmHint = AppLocalizations.tr(
      languageCode,
      'val_email_confirm_suggestion',
    );

    final textColor = requiresAcknowledgement
        ? const Color(0xFF9A3412)
        : const Color(0xFF8A5300);

    return Padding(
      padding: const EdgeInsets.only(top: 5, left: 4, right: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text.rich(
                TextSpan(
                  style: GoogleFonts.poppins(
                    fontSize: 11.5,
                    color: textColor,
                    height: 1.3,
                  ),
                  children: [
                    TextSpan(text: '$didYouMean '),
                    TextSpan(
                      text: '$suggestedEmail?',
                      style: GoogleFonts.poppins(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF4E2A14),
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: onUseSuggested,
                borderRadius: BorderRadius.circular(4),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 1),
                  child: Text(
                    useLabel,
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF4E2A14),
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
              InkWell(
                onTap: onKeepOriginal,
                borderRadius: BorderRadius.circular(4),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 1),
                  child: Text(
                    keepLabel,
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF7C5329),
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (requiresAcknowledgement)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                confirmHint,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: const Color(0xFFB91C1C),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
