import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_error_banner.dart';
import '../../../../core/database/mock_data.dart';
import '../../../../core/errors/auth_failure.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/localization_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/gradient_background.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/validators/email_validator.dart';
import '../../../../core/validators/mobile_validator.dart';
import '../../../manager_portal/data/repositories/staff_repository.dart';
import '../../../manager_portal/presentation/providers/operating_mode_provider.dart';
import '../../../vendor_portal/presentation/providers/delivery_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _otpController = TextEditingController();
  final _identifierFocusNode = FocusNode();
  final _passwordFocusNode = FocusNode();
  final _identifierFieldKey = GlobalKey<FormFieldState<String>>();
  final _passwordFieldKey = GlobalKey<FormFieldState<String>>();
  final _formKey = GlobalKey<FormState>();
  bool _obscurePassword = true;
  bool _otpSent = false;
  StaffModel? _matchedStaff;
  String? _staffAuthError;
  String? _infoBannerMessage;
  int _resendCooldown = 0;
  Timer? _cooldownTimer;

  // Custom Warm Brown Palette linked to AppColors
  static const Color _brandBrown = AppColors.brandBrown;
  static const Color _borderBrown = AppColors.brandBrownLight;
  static const Color _textBrown = AppColors.textBrown;

  @override
  void initState() {
    super.initState();
    _emailController.addListener(_clearErrorsOnInput);
    _passwordController.addListener(_clearErrorsOnInput);
    _otpController.addListener(_clearErrorsOnInput);
    _identifierFocusNode.addListener(() {
      if (!_identifierFocusNode.hasFocus &&
          _emailController.text.trim().isNotEmpty) {
        _identifierFieldKey.currentState?.validate();
      }
    });
    _passwordFocusNode.addListener(() {
      if (!_passwordFocusNode.hasFocus && _passwordController.text.isNotEmpty) {
        _passwordFieldKey.currentState?.validate();
      }
    });
  }

  void _clearErrorsOnInput() {
    if (!mounted) return;
    ref.read(authNotifierProvider.notifier).clearError();
    if (_staffAuthError != null || _infoBannerMessage != null) {
      setState(() {
        _staffAuthError = null;
        _infoBannerMessage = null;
      });
    }
  }

  void _startResendCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _resendCooldown = 60);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _resendCooldown <= 1) {
        timer.cancel();
        if (mounted) setState(() => _resendCooldown = 0);
      } else {
        setState(() => _resendCooldown--);
      }
    });
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _identifierFocusNode.dispose();
    _passwordFocusNode.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  String? _validateIdentifier(String? v, String lang) {
    final val = (v ?? '').trim();
    if (val.isEmpty) {
      return AppLocalizations.tr(lang, 'val_email_required');
    }
    final isPhoneLike =
        !val.contains('@') &&
        !RegExp(r'[a-zA-Z]').hasMatch(val) &&
        RegExp(r'^[\+\d\s\-\(\)\.]+$').hasMatch(val);
    if (isPhoneLike) {
      return AppMobileValidator.formValidator(val, lang);
    }
    return AppEmailValidator.formValidator(val, lang);
  }

  Future<void> _onForgotPassword() async {
    final emailRes = AppEmailValidator.validate(_emailController.text);
    if (!emailRes.isValid) {
      setState(() {
        _infoBannerMessage = null;
      });
      _identifierFieldKey.currentState?.validate();
      _identifierFocusNode.requestFocus();
      return;
    }
    final ok = await ref
        .read(authNotifierProvider.notifier)
        .resetPassword(email: emailRes.normalizedValue!);
    if (!mounted) return;
    if (ok) {
      final lang = ref.read(languageProvider);
      setState(() {
        _infoBannerMessage = AppLocalizations.tr(lang, 'auth_reset_sent_msg');
      });
    }
  }

  Future<void> _onResendVerification() async {
    if (_resendCooldown > 0) return;
    final emailRes = AppEmailValidator.validate(_emailController.text);
    if (!emailRes.isValid) return;
    final ok = await ref
        .read(authNotifierProvider.notifier)
        .resendVerificationEmail(email: emailRes.normalizedValue!);
    if (!mounted) return;
    if (ok) {
      _startResendCooldown();
      final lang = ref.read(languageProvider);
      setState(() {
        _infoBannerMessage =
            AppLocalizations.tr(lang, 'auth_verification_resent_msg');
      });
    }
  }

  void _handleRecoveryAction(AuthRecoveryAction action) {
    switch (action) {
      case AuthRecoveryAction.forgotPassword:
        _onForgotPassword();
        break;
      case AuthRecoveryAction.resendVerification:
        _onResendVerification();
        break;
      case AuthRecoveryAction.retry:
      case AuthRecoveryAction.tryAgain:
        _onSignIn();
        break;
      case AuthRecoveryAction.signIn:
      case AuthRecoveryAction.none:
        ref.read(authNotifierProvider.notifier).clearError();
        break;
    }
  }

  StaffModel? _findRegisteredStaff(String rawInput) {
    final trimmed = rawInput.trim();
    final digits = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digits.length >= 10) {
      final last10 = digits.substring(digits.length - 10);
      for (final s in MockDataStore.staff) {
        if (!s.isActive) continue;
        final sDigits = s.phone.replaceAll(RegExp(r'\D'), '');
        if (sDigits.endsWith(last10)) return s;
      }
    }
    return null;
  }

  String _maskPhone(String phone) {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length <= 4) return digits;
    final last4 = digits.substring(digits.length - 4);
    return 'xxxxxx$last4';
  }

  Future<void> _onSignIn() async {
    if (_otpSent && _matchedStaff != null) {
      if (!_formKey.currentState!.validate()) return;
      ref.read(activeStaffSessionProvider.notifier).state = _matchedStaff;
      if (mounted) {
        context.go(AppRoutes.staffHome);
      }
      return;
    }

    final identifier = _emailController.text.trim();
    final password = _passwordController.text;
    final digits = identifier.replaceAll(RegExp(r'\D'), '');
    final looksLikePhone = !identifier.contains('@') && digits.length >= 10;

    final staff = _findRegisteredStaff(identifier);
    if (staff != null) {
      if (!_formKey.currentState!.validate()) return;
      if (staff.passcode != null &&
          staff.passcode!.isNotEmpty &&
          password != staff.passcode) {
        setState(() {
          _staffAuthError = 'Invalid passcode for ${staff.name}.';
        });
        return;
      }
      setState(() {
        _matchedStaff = staff;
        _staffAuthError = null;
        _otpSent = true;
      });
      return;
    }

    if (looksLikePhone) {
      setState(() {
        _staffAuthError =
            'This mobile number is not registered by a manager. Ask your dairy manager to add you.';
      });
      return;
    }

    if (_staffAuthError != null) {
      setState(() => _staffAuthError = null);
    }

    if (!_formKey.currentState!.validate()) {
      if (_identifierFieldKey.currentState?.hasError ?? false) {
        _identifierFocusNode.requestFocus();
      } else if (_passwordFieldKey.currentState?.hasError ?? false) {
        _passwordFocusNode.requestFocus();
      }
      return;
    }

    final normalizedEmail =
        AppEmailValidator.validate(identifier).normalizedValue ?? identifier;
    final route = await ref.read(authNotifierProvider.notifier).signIn(
          email: normalizedEmail,
          password: password,
        );

    if (route != null && mounted) {
      if (route == AppRoutes.dashboard) {
        await ref.read(businessProfileProvider.notifier).loadForCurrentManager();
      }
      if (mounted) {
        context.go(route);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final isLoading = authState.isLoading;

    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Top Bar with Back arrow & Circular Brand Logo ────
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    InkWell(
                      onTap: () => context.go(AppRoutes.language),
                      borderRadius: BorderRadius.circular(20),
                      splashColor: _brandBrown.withValues(alpha: 0.15),
                      highlightColor: _brandBrown.withValues(alpha: 0.08),
                      child: const Padding(
                        padding: EdgeInsets.all(6.0),
                        child: Icon(
                          Icons.arrow_back,
                          size: 24,
                          color: _brandBrown,
                        ),
                      ),
                    ),
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.90),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _brandBrown.withValues(alpha: 0.35),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _brandBrown.withValues(alpha: 0.10),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      padding: const EdgeInsets.all(2.5),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(9),
                        child: Image.asset(
                          'assets/images/logo.png',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Main Content Area ────────────────────────────────
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 8,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 380),
                      child: _buildDairyCard(authState, isLoading),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Main Frosted Translucent Dairy Card ───────────────────────────
  Widget _buildDairyCard(AsyncValue<void> authState, bool isLoading) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(
          alpha: 0.25,
        ), // Translucent frosted glass
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.6),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: _brandBrown.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // ── Dairy Brand Illustration / Logo ─────────────────────
            SizedBox(
              width: 104,
              height: 78,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    bottom: 0,
                    child: ImageFiltered(
                      imageFilter: ui.ImageFilter.blur(
                        sigmaX: 3.5,
                        sigmaY: 2.0,
                      ),
                      child: Opacity(
                        opacity: 0.65,
                        child: SvgPicture.asset(
                          'assets/svg_file/cowshadow.svg',
                          width: 96,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                  SvgPicture.asset(
                    'assets/svg_file/cowlogo.svg',
                    width: 98,
                    height: 72,
                    fit: BoxFit.contain,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),

            // ── Brand Title ─────────────────────────────────────────
            Text(
              'Dairy Daily',
              style: GoogleFonts.fraunces(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: _brandBrown,
                letterSpacing: 0.2,
              ),
            ),
            const SizedBox(height: 2),

            // ── Subtitle ────────────────────────────────────────────
            Text(
              _otpSent ? 'STAFF OTP VERIFICATION' : 'WELCOME BACK',
              style: GoogleFonts.inter(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: _textBrown,
                letterSpacing: 1.4,
              ),
            ),
            const SizedBox(height: 22),

            if (_otpSent && _matchedStaff != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8DF),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _borderBrown.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'OTP sent to your registered number ${_maskPhone(_matchedStaff!.phone)}',
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: _brandBrown,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${_matchedStaff!.name} · ${MockDataStore.getVendorById(_matchedStaff!.vendorId).businessName}',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: _textBrown,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _otpController,
                keyboardType: TextInputType.number,
                maxLength: 6,
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 4,
                  color: _brandBrown,
                ),
                decoration: InputDecoration(
                  labelText: 'ENTER OTP',
                  hintText: '123456',
                  counterText: '',
                  prefixIcon: const Icon(
                    Icons.lock_clock_outlined,
                    color: _brandBrown,
                    size: 19,
                  ),
                  labelStyle: GoogleFonts.inter(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: _textBrown,
                    letterSpacing: 1.0,
                  ),
                  enabledBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: _borderBrown, width: 1.6),
                  ),
                  focusedBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: _brandBrown, width: 2.2),
                  ),
                ),
                validator: (v) {
                  final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
                  if (digits.length < 4) {
                    return 'Enter the OTP sent to your registered mobile';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => setState(() {
                    _otpSent = false;
                    _matchedStaff = null;
                    _otpController.clear();
                  }),
                  child: Text(
                    'Change account',
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      color: _brandBrown,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
            ] else ...[
              // ── Field: EMAIL OR MOBILE ──────────────────────────────
              _buildUnderlineField(
                fieldKey: _identifierFieldKey,
                focusNode: _identifierFocusNode,
                controller: _emailController,
                label: 'EMAIL OR STAFF MOBILE',
                svgAsset: 'assets/svg_file/mail.svg',
                iconWidth: 20,
                iconHeight: 14,
                keyboardType: TextInputType.emailAddress,
                validator: (v) =>
                    _validateIdentifier(v, ref.read(languageProvider)),
              ),
              const SizedBox(height: 16),

              // ── Field: PASSWORD / PASSCODE ──────────────────────────
              _buildUnderlineField(
                fieldKey: _passwordFieldKey,
                focusNode: _passwordFocusNode,
                controller: _passwordController,
                label: 'PASSWORD / PASSCODE',
                svgAsset: 'assets/svg_file/password.svg',
                iconWidth: 18,
                iconHeight: 18,
                obscureText: _obscurePassword,
                suffixIcon: IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: _textBrown,
                    size: 19,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) {
                    return 'Please enter password or passcode';
                  }
                  if (v.length < 4) {
                    return 'Must be at least 4 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),

              // ── Forgot Password Link ────────────────────────────────
              Align(
                alignment: Alignment.centerRight,
                child: InkWell(
                  onTap: _onForgotPassword,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      'Forgot Password?',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        color: _brandBrown,
                        fontWeight: FontWeight.w600,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
              ),
            ],
            if (_infoBannerMessage != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0xFF81C784),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.check_circle_outline_rounded,
                      color: Color(0xFF2E7D32),
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _infoBannerMessage!,
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          color: const Color(0xFF1B5E20),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (_staffAuthError != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.error.withValues(alpha: 0.3),
                  ),
                ),
                child: Text(
                  _staffAuthError!,
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    color: AppColors.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],

            // ── Error Message Banner if any ─────────────────────────
            if (authState.hasError) ...[
              const SizedBox(height: 12),
              AuthErrorBanner(
                error: authState.error!,
                operation: AuthOperation.signIn,
                actionCooldownLabel: _resendCooldown > 0 &&
                        authState.error is AuthFailure &&
                        (authState.error as AuthFailure).recoveryAction ==
                            AuthRecoveryAction.resendVerification
                    ? '${AppLocalizations.tr(ref.watch(languageProvider), 'auth_resend_wait')} ${_resendCooldown}s'
                    : null,
                onAction: _handleRecoveryAction,
              ),
            ],
            const SizedBox(height: 22),

            // ── Submit Action Button (SIGN IN) ──────────────────────
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                onPressed: isLoading ? null : _onSignIn,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _brandBrown,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  shadowColor: _brandBrown.withValues(alpha: 0.35),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        _otpSent ? 'VERIFY & SIGN IN' : 'SIGN IN',
                        style: GoogleFonts.inter(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.4,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 16),

            // ── Footer: Don't have an account? Sign Up ──────────────
            RichText(
              text: TextSpan(
                text: "Don't have an account? ",
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  color: _textBrown,
                  fontWeight: FontWeight.w500,
                ),
                children: [
                  TextSpan(
                    text: 'Sign Up',
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      color: _brandBrown,
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.underline,
                    ),
                    recognizer: TapGestureRecognizer()
                      ..onTap = () => context.go(AppRoutes.signup),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Custom Underline Input Field with Perfect Icon Alignment ─────
  Widget _buildUnderlineField({
    Key? fieldKey,
    FocusNode? focusNode,
    required TextEditingController controller,
    required String label,
    required String svgAsset,
    required double iconWidth,
    required double iconHeight,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    Widget? suffixIcon,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      key: fieldKey,
      focusNode: focusNode,
      controller: controller,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      keyboardType: keyboardType,
      obscureText: obscureText,
      style: GoogleFonts.inter(
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        color: _brandBrown,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.inter(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: _textBrown,
          letterSpacing: 1.0,
        ),
        floatingLabelBehavior: FloatingLabelBehavior.auto,
        prefixIcon: Container(
          width: 30,
          height: 24,
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.only(right: 8, bottom: 2),
          child: SvgPicture.asset(
            svgAsset,
            width: iconWidth,
            height: iconHeight,
            fit: BoxFit.contain,
          ),
        ),
        prefixIconConstraints: const BoxConstraints(
          minWidth: 30,
          minHeight: 24,
        ),
        suffixIcon: suffixIcon,
        filled: false,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 5),
        enabledBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: _borderBrown, width: 1.6),
        ),
        focusedBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: _brandBrown, width: 2.2),
        ),
        errorBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: AppColors.error, width: 1.6),
        ),
        focusedErrorBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: AppColors.error, width: 2.0),
        ),
      ),
      validator: validator,
    );
  }
}
