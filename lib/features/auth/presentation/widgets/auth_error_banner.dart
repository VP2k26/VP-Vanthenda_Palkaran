import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/errors/auth_error_handler.dart';
import '../../../../core/errors/auth_failure.dart';
import '../../../../core/localization/localization_provider.dart';
import '../../../../core/theme/app_colors.dart';

/// Reusable Modern Heritage inline authentication error banner.
/// Displays localized title, clear explanation, and optional recovery action.
class AuthErrorBanner extends ConsumerWidget {
  final Object error;
  final AuthOperation operation;
  final void Function(AuthRecoveryAction action)? onAction;
  final String? actionCooldownLabel;

  const AuthErrorBanner({
    super.key,
    required this.error,
    this.operation = AuthOperation.signIn,
    this.onAction,
    this.actionCooldownLabel,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    final failure = error is AuthFailure
        ? error as AuthFailure
        : AuthErrorHandler.handle(error, operation: operation);

    final title = failure.localizedTitle(lang);
    final message = failure.localizedMessage(lang);
    final actionLabel = actionCooldownLabel ?? failure.localizedActionLabel(lang);

    final IconData iconData = failure.isOfflineError
        ? Icons.wifi_off_rounded
        : failure.requiresReauthentication
        ? Icons.lock_clock_rounded
        : Icons.error_outline_rounded;

    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.error.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.error.withValues(alpha: 0.32),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(iconData, color: AppColors.error, size: 18),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      color: AppColors.error,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    message,
                    style: GoogleFonts.inter(
                      color: AppColors.textBrown,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      height: 1.3,
                    ),
                  ),
                  if (actionLabel != null &&
                      failure.recoveryAction != AuthRecoveryAction.none &&
                      onAction != null) ...[
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: actionCooldownLabel != null
                          ? null
                          : () => onAction!(failure.recoveryAction),
                      borderRadius: BorderRadius.circular(6),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                          actionLabel,
                          style: GoogleFonts.inter(
                            color: actionCooldownLabel != null
                                ? AppColors.textBrown.withValues(alpha: 0.55)
                                : AppColors.brandBrown,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            decoration: actionCooldownLabel != null
                                ? TextDecoration.none
                                : TextDecoration.underline,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
