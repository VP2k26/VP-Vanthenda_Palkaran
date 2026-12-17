import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/localization_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/transitions/transitions.dart';
import '../../../../main.dart';
import '../providers/auth_provider.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  bool _isNavigating = false;
  bool _hasNavigated = false;
  bool _hasError = false;
  bool _isRetrying = false;

  Future<void> _handleNavigation() async {
    if (_isNavigating || _hasNavigated || !mounted) return;
    _isNavigating = true;
    final sw = Stopwatch()..start();

    try {
      final initErr = ref.read(startupInitErrorProvider);
      if (initErr != null) {
        if (mounted) setState(() => _hasError = true);
        return;
      }

      final route = await ref
          .read(authNotifierProvider.notifier)
          .restoreSessionRoute();
      if (!mounted) return;
      _hasNavigated = true;
      if (kDebugMode) {
        debugPrint('[STARTUP] First usable screen displayed ($route, ${sw.elapsedMilliseconds}ms)');
      }
      context.go(route);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[STARTUP] Splash navigation error: ${e.runtimeType}');
      }
      if (mounted) {
        setState(() => _hasError = true);
      }
    } finally {
      _isNavigating = false;
    }
  }

  Future<void> _retryStartup() async {
    if (_isRetrying || !mounted) return;
    setState(() {
      _isRetrying = true;
      _hasError = false;
    });
    final initErr = await initializeEssentialAppServices();
    if (!mounted) return;
    ref.read(startupInitErrorProvider.notifier).state = initErr;
    setState(() => _isRetrying = false);
    if (initErr != null) {
      setState(() => _hasError = true);
      return;
    }
    await _handleNavigation();
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) {
      final lang = ref.watch(languageProvider);
      return Scaffold(
        backgroundColor: const Color(0xFFFFF8EC),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE4D4B7)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.cloud_off_rounded,
                        size: 44,
                        color: AppColors.brandBrown,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        AppLocalizations.tr(lang, 'startup_recovery_title'),
                        textAlign: TextAlign.center,
                        style: GoogleFonts.fraunces(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.brandBrown,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        AppLocalizations.tr(lang, 'startup_recovery_msg'),
                        textAlign: TextAlign.center,
                        style: GoogleFonts.outfit(
                          fontSize: 14,
                          color: const Color(0xFF79502C),
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _isRetrying ? null : _retryStartup,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.brandBrown,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: _isRetrying
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.refresh_rounded, size: 18),
                          label: Text(
                            AppLocalizations.tr(lang, 'auth_action_retry'),
                            style: GoogleFonts.outfit(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return AnimatedSplashTransition(
      onAnimationComplete: _handleNavigation,
    );
  }
}
