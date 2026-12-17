import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_error_banner.dart';
import '../../../../core/errors/auth_failure.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/localization/localization_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/gradient_background.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/validators/email_typo_banner.dart';
import '../../../../core/validators/email_typo_detector.dart';
import '../../../../core/validators/email_validator.dart';
import '../../../../core/validators/input_normalizer.dart';
import '../../../../core/validators/mobile_validator.dart';
import '../../../../core/validators/password_strength_line.dart';
import '../../../../core/validators/password_validator.dart';
import '../../../customer_portal/presentation/providers/customer_profile_provider.dart';
import '../../../manager_portal/presentation/providers/operating_mode_provider.dart';
import '../../../manager_portal/presentation/screens/catalog_setup/vendor_setup_screen.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen>
    with SingleTickerProviderStateMixin {
  final _usernameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  final _usernameFocusNode = FocusNode();
  final _phoneFocusNode = FocusNode();
  final _emailFocusNode = FocusNode();
  final _passwordFocusNode = FocusNode();

  final _usernameFieldKey = GlobalKey<FormFieldState<String>>();
  final _phoneFieldKey = GlobalKey<FormFieldState<String>>();
  final _emailFieldKey = GlobalKey<FormFieldState<String>>();
  final _passwordFieldKey = GlobalKey<FormFieldState<String>>();

  final _typoTracker = EmailTypoTracker();

  // Manager-Specific Business Details Controllers
  final _dairyNameController = TextEditingController(
    text: 'Sri Krishna Dairy & Milk Supply',
  );
  final _addressController = TextEditingController(
    text: '14, North Car Street, Triplicane, Chennai',
  );
  final _upiIdController = TextEditingController(
    text: 'srikrishna.dairy@okaxis',
  );
  final double _cowRate = 54.0;
  final double _buffaloRate = 64.0;
  final BusinessOperatingMode _operatingMode = BusinessOperatingMode.solo;
  CustomerGender _customerGender = CustomerGender.male;

  final _formKey = GlobalKey<FormState>();

  String _selectedRole = 'customer'; // 'vendor', 'manager', 'customer'
  int _currentRoleIndex = 2; // 0: vendor, 1: manager, 2: customer
  int _previousRoleIndex = 2;

  AnimationController? _liquidAnimController;
  Animation<double>? _liquidAnimation;

  bool _obscurePassword = true;
  bool _agreeToTerms = false;
  bool _emailSent = false;
  bool _businessSetupDone = false;
  int _resendCooldown = 0;
  String? _resendInfoMessage;
  Timer? _resendTimer;

  // Custom Warm Brown Palette linked to AppColors
  static const Color _brandBrown = AppColors.brandBrown;
  static const Color _borderBrown = AppColors.brandBrownLight;
  static const Color _textBrown = AppColors.textBrown;
  static const Color _unselectedYellow = Color(0xFFFFF2BD);

  void _ensureAnimationInitialized() {
    if (_liquidAnimController == null) {
      _liquidAnimController = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 260),
      );
      _liquidAnimation = CurvedAnimation(
        parent: _liquidAnimController!,
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _onFieldChanged() {
    if (!mounted) return;
    ref.read(authNotifierProvider.notifier).clearError();
    setState(() {});
  }

  void _startResendCooldown() {
    _resendTimer?.cancel();
    setState(() => _resendCooldown = 60);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _resendCooldown <= 1) {
        timer.cancel();
        if (mounted) setState(() => _resendCooldown = 0);
      } else {
        setState(() => _resendCooldown--);
      }
    });
  }

  Future<void> _onResendVerification() async {
    if (_resendCooldown > 0) return;
    final ok = await ref
        .read(authNotifierProvider.notifier)
        .resendVerificationEmail(email: _emailController.text.trim());
    if (!mounted) return;
    if (ok) {
      _startResendCooldown();
      final lang = ref.read(languageProvider);
      setState(() {
        _resendInfoMessage =
            AppLocalizations.tr(lang, 'auth_verification_resent_msg');
      });
    }
  }

  bool get _areAllFieldsFilled =>
      _usernameController.text.trim().isNotEmpty &&
      AppMobileValidator.validate(_phoneController.text).isValid &&
      AppEmailValidator.validate(_emailController.text).isValid &&
      AppPasswordValidator.validate(_passwordController.text).isValid &&
      (_selectedRole != 'manager' || _businessSetupDone) &&
      _agreeToTerms;

  @override
  void initState() {
    super.initState();
    _ensureAnimationInitialized();
    _usernameController.addListener(_onFieldChanged);
    _phoneController.addListener(_onFieldChanged);
    _emailController.addListener(_onEmailChanged);
    _passwordController.addListener(_onFieldChanged);

    _usernameFocusNode.addListener(() {
      if (!_usernameFocusNode.hasFocus &&
          _usernameController.text.trim().isNotEmpty) {
        _usernameFieldKey.currentState?.validate();
      }
    });
    _phoneFocusNode.addListener(() {
      if (!_phoneFocusNode.hasFocus &&
          _phoneController.text.trim().isNotEmpty) {
        _phoneFieldKey.currentState?.validate();
      }
    });
    _emailFocusNode.addListener(() {
      if (!_emailFocusNode.hasFocus &&
          _emailController.text.trim().isNotEmpty) {
        _emailFieldKey.currentState?.validate();
        setState(() {
          _typoTracker.evaluate(_emailController.text);
        });
      }
    });
    _passwordFocusNode.addListener(() {
      if (!_passwordFocusNode.hasFocus && _passwordController.text.isNotEmpty) {
        _passwordFieldKey.currentState?.validate();
      }
    });
  }

  void _onEmailChanged() {
    _typoTracker.evaluate(_emailController.text);
    _onFieldChanged();
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _liquidAnimController?.dispose();
    _usernameFocusNode.dispose();
    _phoneFocusNode.dispose();
    _emailFocusNode.dispose();
    _passwordFocusNode.dispose();
    _usernameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _dairyNameController.dispose();
    _addressController.dispose();
    _upiIdController.dispose();
    super.dispose();
  }

  void _onRoleSelected(String role, int index) {
    if (_currentRoleIndex == index) return;
    _ensureAnimationInitialized();
    HapticFeedback.lightImpact();
    setState(() {
      _previousRoleIndex = _currentRoleIndex;
      _currentRoleIndex = index;
      _selectedRole = role;
    });
    _liquidAnimController?.forward(from: 0.0);
  }

  void _onSkipForTesting() {
    HapticFeedback.lightImpact();
    if (_selectedRole == 'manager') {
      ref
          .read(businessProfileProvider.notifier)
          .updateProfile(
            BusinessProfileState(
              dairyName: _dairyNameController.text.trim().isEmpty
                  ? 'Sri Krishna Dairy & Milk Supply'
                  : _dairyNameController.text.trim(),
              ownerName: _usernameController.text.trim().isEmpty
                  ? 'Sundar Rajan'
                  : _usernameController.text.trim(),
              phone: _phoneController.text.trim().isEmpty
                  ? '+91 98765 43210'
                  : _phoneController.text.trim(),
              address: _addressController.text.trim().isEmpty
                  ? '14, North Car Street, Triplicane, Chennai'
                  : _addressController.text.trim(),
              upiId: _upiIdController.text.trim().isEmpty
                  ? 'srikrishna.dairy@okaxis'
                  : _upiIdController.text.trim(),
              cowMilkRate: _cowRate,
              buffaloMilkRate: _buffaloRate,
              operatingMode: _operatingMode,
            ),
          );
      context.go(AppRoutes.dashboard);
    } else if (_selectedRole == 'vendor') {
      context.go(AppRoutes.staffHome);
    } else {
      ref
          .read(customerProfileProvider.notifier)
          .updateProfile(
            fullName: _usernameController.text.trim().isEmpty
                ? (_customerGender == CustomerGender.female
                      ? 'Priya Sundar'
                      : 'Sundar Rajan')
                : _usernameController.text.trim(),
            phone: _phoneController.text.trim().isEmpty
                ? '+91 98401 98765'
                : _phoneController.text.trim(),
            email: _emailController.text.trim().isEmpty
                ? 'customer@gmail.com'
                : _emailController.text.trim(),
            address: '12/4, North Car Street, Triplicane, Chennai 600005',
            gateNote: 'Leave bottles in wire basket outside grill gate',
            gender: _customerGender,
          );
      context.go(AppRoutes.customerHome);
    }
  }

  Future<void> _onSignUp() async {
    if (!_formKey.currentState!.validate()) {
      if (_usernameFieldKey.currentState?.hasError ?? false) {
        _usernameFocusNode.requestFocus();
      } else if (_phoneFieldKey.currentState?.hasError ?? false) {
        _phoneFocusNode.requestFocus();
      } else if (_emailFieldKey.currentState?.hasError ?? false) {
        _emailFocusNode.requestFocus();
      } else if (_passwordFieldKey.currentState?.hasError ?? false) {
        _passwordFocusNode.requestFocus();
      }
      return;
    }

    // Require explicit user acknowledgement if a domain typo suggestion is active.
    _typoTracker.evaluate(_emailController.text);
    if (_typoTracker.hasUnacknowledgedSuggestion) {
      setState(() {
        _typoTracker.requiresAcknowledgement = true;
      });
      _emailFocusNode.requestFocus();
      return;
    }

    if (!_agreeToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please agree to the Terms of Service & Privacy Policy'),
          backgroundColor: _brandBrown,
        ),
      );
      return;
    }

    final normalizedEmail =
        AppEmailValidator.validate(_emailController.text).normalizedValue ??
        _emailController.text.trim();
    final normalizedPhone =
        AppMobileValidator.normalizeToE164(_phoneController.text) ??
        _phoneController.text.trim();

    switch (_selectedRole) {
      case 'manager':
        // Preserve any 3-step business details already filled, while syncing signup name/email/phone
        final existing = ref.read(businessProfileProvider);
        final updatedManagerProfile = existing.copyWith(
          ownerName: _usernameController.text.trim(),
          email: normalizedEmail,
          phone: normalizedPhone,
        );
        ref
            .read(businessProfileProvider.notifier)
            .updateProfile(updatedManagerProfile);
        await ref
            .read(vendorProfileRepositoryProvider)
            .savePendingProfileForEmail(normalizedEmail, updatedManagerProfile);
        break;
      case 'vendor':
        break;
      case 'customer':
      default:
        ref
            .read(customerProfileProvider.notifier)
            .updateProfile(
              fullName: _usernameController.text.trim().isEmpty
                  ? (_customerGender == CustomerGender.female
                        ? 'Priya Sundar'
                        : 'Sundar Rajan')
                  : _usernameController.text.trim(),
              phone: normalizedPhone.isEmpty ? '+919840198765' : normalizedPhone,
              email: normalizedEmail.isEmpty
                  ? 'customer@gmail.com'
                  : normalizedEmail,
              address: '12/4, North Car Street, Triplicane, Chennai 600005',
              gateNote: 'Leave bottles in wire basket outside grill gate',
              gender: _customerGender,
            );
        break;
    }

    final route = await ref.read(authNotifierProvider.notifier).signUp(
          email: normalizedEmail,
          password: _passwordController.text,
          username: _usernameController.text.trim(),
          phone: normalizedPhone,
          role: _selectedRole,
        );

    if (!mounted) return;
    if (route != null) {
      if (_selectedRole == 'customer') {
        context.go(AppRoutes.customerSelectVendor);
      } else if (_selectedRole == 'manager') {
        await ref.read(businessProfileProvider.notifier).syncCurrentToBackend();
        if (!mounted) return;
        if (_businessSetupDone) {
          context.go(AppRoutes.dashboard);
        } else {
          context.go(route);
        }
      } else {
        context.go(route);
      }
    } else {
      final hasError = ref.read(authNotifierProvider).hasError;
      if (!hasError) {
        setState(() => _emailSent = true);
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
              // Ã¢â€â‚¬Ã¢â€â‚¬ Top Bar with Back arrow & Circular Brand Logo + Skip Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    InkWell(
                      onTap: () => context.go(AppRoutes.login),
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
                    Row(
                      children: [
                        TextButton.icon(
                          onPressed: _onSkipForTesting,
                          style: TextButton.styleFrom(
                            backgroundColor: const Color(
                              0xFFFFF3AB,
                            ).withValues(alpha: 0.65),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: BorderSide(
                                color: _brandBrown.withValues(alpha: 0.35),
                                width: 0.8,
                              ),
                            ),
                          ),
                          icon: const Icon(
                            Icons.fast_forward_rounded,
                            size: 14,
                            color: _brandBrown,
                          ),
                          label: Text(
                            'Skip (Test)',
                            style: GoogleFonts.inter(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: _brandBrown,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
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
                  ],
                ),
              ),

              // Ã¢â€â‚¬Ã¢â€â‚¬ Main Content Area (Perfect Mobile Fit) Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 4,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 380),
                      child: _emailSent
                          ? _buildEmailSentCard()
                          : _buildDairyCard(authState, isLoading),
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

  // Ã¢â€â‚¬Ã¢â€â‚¬ Main Frosted Translucent Dairy Card Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
  Widget _buildDairyCard(AsyncValue<void> authState, bool isLoading) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.25),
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
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Ã¢â€â‚¬Ã¢â€â‚¬ Dairy Brand Illustration / Logo Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
            SizedBox(
              width: 100,
              height: 74,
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
                          width: 95,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                  SvgPicture.asset(
                    'assets/svg_file/cowlogo.svg',
                    width: 95,
                    height: 68,
                    fit: BoxFit.contain,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 2),

            // Ã¢â€â‚¬Ã¢â€â‚¬ Brand Title Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
            Text(
              'Dairy Daily',
              style: GoogleFonts.fraunces(
                fontSize: 23,
                fontWeight: FontWeight.w700,
                color: _brandBrown,
                letterSpacing: 0.2,
              ),
            ),
            const SizedBox(height: 2),

            // Ã¢â€â‚¬Ã¢â€â‚¬ Subtitle Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
            Text(
              'CREATE YOUR ACCOUNT',
              style: GoogleFonts.inter(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: _textBrown,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 12),

            // Ã¢â€â‚¬Ã¢â€â‚¬ 3-Role Liquid Gooey Stretchy Selector Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
            _buildRoleSelector(),
            const SizedBox(height: 14),

            // Ã¢â€â‚¬Ã¢â€â‚¬ Field: USERNAME Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
            _buildUnderlineField(
              fieldKey: _usernameFieldKey,
              focusNode: _usernameFocusNode,
              controller: _usernameController,
              label: 'USERNAME',
              svgAsset: 'assets/svg_file/username.svg',
              iconWidth: 18,
              iconHeight: 18,
              keyboardType: TextInputType.name,
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Please enter username';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),

            // Ã¢â€â‚¬Ã¢â€â‚¬ Field: MOBILE NUMBER Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
            _buildUnderlineField(
              fieldKey: _phoneFieldKey,
              focusNode: _phoneFocusNode,
              controller: _phoneController,
              label: 'MOBILE NUMBER',
              svgAsset: 'assets/svg_file/call.svg',
              iconWidth: 16,
              iconHeight: 20,
              keyboardType: TextInputType.phone,
              inputFormatters: const [MobileInputFormatter()],
              validator: (v) => AppMobileValidator.formValidator(
                v,
                ref.read(languageProvider),
              ),
            ),
            const SizedBox(height: 12),

            // Ã¢â€â‚¬Ã¢â€â‚¬ Field: EMAIL Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
            _buildUnderlineField(
              fieldKey: _emailFieldKey,
              focusNode: _emailFocusNode,
              controller: _emailController,
              label: 'EMAIL',
              svgAsset: 'assets/svg_file/mail.svg',
              iconWidth: 20,
              iconHeight: 14,
              keyboardType: TextInputType.emailAddress,
              validator: (v) => AppEmailValidator.formValidator(
                v,
                ref.read(languageProvider),
              ),
            ),
            if (_typoTracker.activeSuggestion != null)
              EmailTypoSuggestionBanner(
                suggestedEmail: _typoTracker.activeSuggestion!,
                languageCode: ref.watch(languageProvider),
                requiresAcknowledgement: _typoTracker.requiresAcknowledgement,
                onUseSuggested: () {
                  final suggested = _typoTracker.activeSuggestion!;
                  setState(() {
                    _emailController.text = suggested;
                    _emailController.selection = TextSelection.collapsed(
                      offset: suggested.length,
                    );
                    _typoTracker.evaluate(suggested);
                  });
                  _emailFieldKey.currentState?.validate();
                },
                onKeepOriginal: () {
                  setState(() {
                    _typoTracker.dismissCurrent(_emailController.text);
                  });
                },
              ),
            const SizedBox(height: 12),

            // Ã¢â€â‚¬Ã¢â€â‚¬ Field: PASSWORD Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
            _buildUnderlineField(
              fieldKey: _passwordFieldKey,
              focusNode: _passwordFocusNode,
              controller: _passwordController,
              label: 'PASSWORD',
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
              validator: (v) => AppPasswordValidator.formValidator(
                v,
                ref.read(languageProvider),
              ),
            ),
            PasswordStrengthLine(
              password: _passwordController.text,
              languageCode: ref.watch(languageProvider),
            ),
            const SizedBox(height: 14),

            // Ã¢â€â‚¬Ã¢â€â‚¬ Customer Profile Avatar / Gender Selection Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
            if (_selectedRole == 'customer') ...[
              _buildCustomerGenderSection(),
              const SizedBox(height: 14),
            ],

            // Ã¢â€â‚¬Ã¢â€â‚¬ Manager Next-Step Business Setup Hint Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
            if (_selectedRole == 'manager') ...[
              InkWell(
                key: const ValueKey('manager-business-setup-btn'),
                onTap: () async {
                  HapticFeedback.selectionClick();
                  final existing = ref.read(businessProfileProvider);
                  ref.read(businessProfileProvider.notifier).updateProfile(
                        existing.copyWith(
                          ownerName: _usernameController.text.trim(),
                          email: _emailController.text.trim(),
                          phone: _phoneController.text.trim(),
                        ),
                      );
                  final completed = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) =>
                          const VendorSetupScreen(returnToSignup: true),
                    ),
                  );
                  if (completed == true && mounted) {
                    setState(() => _businessSetupDone = true);
                  }
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: _businessSetupDone
                        ? const Color(0xFFE8F5E9)
                        : const Color(0xFFFFF6D6),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _businessSetupDone
                          ? const Color(0xFF4CAF50)
                          : _brandBrown.withValues(alpha: 0.35),
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _businessSetupDone
                            ? Icons.check_circle_rounded
                            : Icons.storefront_rounded,
                        size: 20,
                        color: _businessSetupDone
                            ? const Color(0xFF2E7D32)
                            : _brandBrown,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _businessSetupDone
                                  ? 'Business Details Completed'
                                  : 'Set Up Business Details',
                              style: GoogleFonts.inter(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: _businessSetupDone
                                    ? const Color(0xFF1B5E20)
                                    : _brandBrown,
                              ),
                            ),
                            Text(
                              _businessSetupDone
                                  ? 'Tap to edit your 3-step dairy & rate setup'
                                  : 'Fill 3-step dairy, route & milk rate details',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                color: _textBrown,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 14,
                        color: _businessSetupDone
                            ? const Color(0xFF2E7D32)
                            : _brandBrown,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],

            // Ã¢â€â‚¬Ã¢â€â‚¬ Terms & Privacy Checkbox Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SizedBox(
                  width: 22,
                  height: 22,
                  child: Checkbox(
                    value: _agreeToTerms,
                    onChanged: (val) =>
                        setState(() => _agreeToTerms = val ?? false),
                    activeColor: _brandBrown,
                    checkColor: Colors.white,
                    side: const BorderSide(color: _borderBrown, width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      text: 'I agree to the ',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        color: _textBrown,
                        fontWeight: FontWeight.w500,
                      ),
                      children: [
                        TextSpan(
                          text: 'Terms of Service',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: _brandBrown,
                            fontWeight: FontWeight.w700,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                        const TextSpan(text: ' & '),
                        TextSpan(
                          text: 'Privacy Policy',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: _brandBrown,
                            fontWeight: FontWeight.w700,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            if (authState.hasError) ...[
              AuthErrorBanner(
                error: authState.error!,
                operation: AuthOperation.signUp,
                onAction: (action) {
                  if (action == AuthRecoveryAction.signIn) {
                    context.go(AppRoutes.login);
                  } else if (action == AuthRecoveryAction.tryAgain ||
                      action == AuthRecoveryAction.retry) {
                    _onSignUp();
                  }
                },
              ),
              const SizedBox(height: 12),
            ],

            // â”€â”€ Submit Action Button (For Manager, activated after 3-step setup) â”€â”€
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: (isLoading || !_areAllFieldsFilled)
                    ? null
                    : _onSignUp,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _brandBrown,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: _brandBrown.withValues(alpha: 0.35),
                  disabledForegroundColor: Colors.white.withValues(alpha: 0.8),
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
                        'SIGN UP',
                        style: GoogleFonts.inter(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 10),

            // Ã¢â€â‚¬Ã¢â€â‚¬ Secondary Skip Button for Fast Testing Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
            SizedBox(
              width: double.infinity,
              height: 40,
              child: OutlinedButton(
                onPressed: _onSkipForTesting,
                style: OutlinedButton.styleFrom(
                  foregroundColor: _brandBrown,
                  side: BorderSide(
                    color: _brandBrown.withValues(alpha: 0.4),
                    width: 1.1,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  'Skip Setup (Testing Mode)',
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: _brandBrown,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Ã¢â€â‚¬Ã¢â€â‚¬ Footer: Already have account? Log In Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
            RichText(
              text: TextSpan(
                text: 'Already have an account? ',
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  color: _textBrown,
                  fontWeight: FontWeight.w500,
                ),
                children: [
                  TextSpan(
                    text: 'Log In',
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      color: _brandBrown,
                      fontWeight: FontWeight.w700,
                      decoration: TextDecoration.underline,
                    ),
                    recognizer: TapGestureRecognizer()
                      ..onTap = () => context.go(AppRoutes.login),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Ã¢â€â‚¬Ã¢â€â‚¬ Customer Profile Avatar / Gender Selection Section Widget Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
  Widget _buildCustomerGenderSection() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF6EE).withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _brandBrown.withValues(alpha: 0.25),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.face_rounded, size: 18, color: _brandBrown),
              const SizedBox(width: 7),
              Text(
                'Customer Profile Avatar',
                style: GoogleFonts.fraunces(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: _brandBrown,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildGenderOptionCard(
                  gender: CustomerGender.female,
                  label: 'Women Profile',
                  asset: 'assets/svg_file/women profile.svg',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildGenderOptionCard(
                  gender: CustomerGender.male,
                  label: 'Men Profile',
                  asset: 'assets/svg_file/mens profile.svg',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGenderOptionCard({
    required CustomerGender gender,
    required String label,
    required String asset,
  }) {
    final isSelected = _customerGender == gender;
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _customerGender = gender);
      },
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? _brandBrown : Colors.white.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? _brandBrown
                : _borderBrown.withValues(alpha: 0.5),
            width: isSelected ? 1.6 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: _brandBrown.withValues(alpha: 0.15),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected
                    ? const Color(0xFFFFF3AB)
                    : const Color(0xFFFAF6EE),
              ),
              child: ClipOval(
                child: SvgPicture.asset(
                  asset,
                  fit: BoxFit.cover,
                  colorFilter: ColorFilter.mode(
                    isSelected ? _brandBrown : const Color(0xFF5A3E2B),
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: isSelected ? const Color(0xFFFFF3AB) : _brandBrown,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }


  // Ã¢â€â‚¬Ã¢â€â‚¬ 3-Role Segmented Selector with Gooey Liquid Stretchy Physics Ã¢â€â‚¬Ã¢â€â‚¬
  Widget _buildRoleSelector() {
    _ensureAnimationInitialized();

    return LayoutBuilder(
      builder: (context, constraints) {
        final double totalWidth = constraints.maxWidth;
        final double tabWidth = totalWidth / 3;

        return Container(
          height: 64,
          decoration: BoxDecoration(
            color: _unselectedYellow.withValues(alpha: 0.40),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _brandBrown, width: 1.6),
            boxShadow: [
              BoxShadow(
                color: _brandBrown.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16.4),
            child: Stack(
              children: [
                // Ã¢â€â‚¬Ã¢â€â‚¬ The Liquid Gooey Active Indicator Background Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
                AnimatedBuilder(
                  animation: _liquidAnimation!,
                  builder: (context, child) {
                    final progress = _liquidAnimController!.isAnimating
                        ? _liquidAnimation!.value
                        : 1.0;
                    return CustomPaint(
                      size: Size(totalWidth, 64),
                      painter: LiquidIndicatorPainter(
                        fromIndex: _previousRoleIndex,
                        toIndex: _currentRoleIndex,
                        progress: progress,
                        tabWidth: tabWidth,
                      ),
                    );
                  },
                ),

                // Ã¢â€â‚¬Ã¢â€â‚¬ Interactive Segments Row Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
                Row(
                  children: [
                    _buildRoleSegment(
                      role: 'vendor',
                      index: 0,
                      label: 'Vendor',
                      selectedAsset: 'assets/svg_file/van_selected.svg',
                      unselectedAsset: 'assets/svg_file/van_unselected.svg',
                    ),
                    _buildRoleSegment(
                      role: 'manager',
                      index: 1,
                      label: 'Manager',
                      selectedAsset: 'assets/svg_file/manager_selected.svg',
                      unselectedAsset: 'assets/svg_file/manager_unselected.svg',
                    ),
                    _buildRoleSegment(
                      role: 'customer',
                      index: 2,
                      label: 'Customer',
                      selectedAsset:
                          'assets/images/customer_splash_selected.png',
                      unselectedAsset:
                          'assets/images/customer_splash_unselected.png',
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Ã¢â€â‚¬Ã¢â€â‚¬ Individual Role Segment with Dynamic Floating Buoy Transform Ã¢â€â‚¬Ã¢â€â‚¬
  Widget _buildRoleSegment({
    required String role,
    required int index,
    required String label,
    required String selectedAsset,
    required String unselectedAsset,
  }) {
    final isSelected = _selectedRole == role;
    final currentAsset = isSelected ? selectedAsset : unselectedAsset;

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _onRoleSelected(role, index),
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutBack,
            alignment: Alignment.center,
            transform: Matrix4.translationValues(0, isSelected ? -2.5 : 0, 0),
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedScale(
                  scale: isSelected ? 1.08 : 0.94,
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutBack,
                  child: SizedBox(
                    height: 28,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: currentAsset.endsWith('.svg')
                          ? SvgPicture.asset(
                              currentAsset,
                              key: ValueKey('${role}_$isSelected'),
                              fit: BoxFit.contain,
                            )
                          : Image.asset(
                              currentAsset,
                              key: ValueKey('${role}_$isSelected'),
                              fit: BoxFit.contain,
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 250),
                  style: GoogleFonts.inter(
                    fontSize: isSelected ? 12 : 11.2,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected ? const Color(0xFFFFFDE0) : _brandBrown,
                    letterSpacing: isSelected ? 0.3 : 0.0,
                  ),
                  child: Text(label),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Ã¢â€â‚¬Ã¢â€â‚¬ Custom Underline Input Field with Perfect Icon Alignment Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
  Widget _buildUnderlineField({
    Key? fieldKey,
    FocusNode? focusNode,
    required TextEditingController controller,
    required String label,
    required String svgAsset,
    required double iconWidth,
    required double iconHeight,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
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
      inputFormatters: inputFormatters,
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

  // Ã¢â€â‚¬Ã¢â€â‚¬ Email Verification Pending Card Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
  Widget _buildEmailSentCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.8),
            blurRadius: 24,
            spreadRadius: 4,
          ),
          BoxShadow(
            color: _brandBrown.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: _brandBrown.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.mark_email_read_outlined,
              color: _brandBrown,
              size: 32,
            ),
          ),
          const SizedBox(height: 16),
          Builder(
            builder: (context) {
              final lang = ref.watch(languageProvider);
              final masked = InputNormalizer.maskEmail(_emailController.text);
              return Column(
                children: [
                  Text(
                    AppLocalizations.tr(lang, 'auth_verify_title'),
                    style: GoogleFonts.fraunces(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: _brandBrown,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${AppLocalizations.tr(lang, 'auth_verify_subtitle')}\n\n$masked',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: _textBrown,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          if (ref.watch(authNotifierProvider).hasError) ...[
            AuthErrorBanner(
              error: ref.watch(authNotifierProvider).error!,
              operation: AuthOperation.resendVerification,
              onAction: (_) => _onResendVerification(),
            ),
            const SizedBox(height: 14),
          ],
          if (_resendInfoMessage != null) ...[
            Text(
              _resendInfoMessage!,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF2E7D32),
              ),
            ),
            const SizedBox(height: 12),
          ],
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              onPressed: () => context.go(AppRoutes.login),
              style: ElevatedButton.styleFrom(
                backgroundColor: _brandBrown,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                AppLocalizations.tr(
                  ref.watch(languageProvider),
                  'auth_verify_return_login',
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 40,
            child: OutlinedButton(
              onPressed: (_resendCooldown > 0 ||
                      ref.watch(authNotifierProvider).isLoading)
                  ? null
                  : _onResendVerification,
              style: OutlinedButton.styleFrom(
                foregroundColor: _brandBrown,
                side: BorderSide(
                  color: _brandBrown.withValues(alpha: 0.4),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                _resendCooldown > 0
                    ? '${AppLocalizations.tr(ref.watch(languageProvider), 'auth_resend_wait')} ${_resendCooldown}s'
                    : AppLocalizations.tr(
                        ref.watch(languageProvider),
                        'auth_action_resend_verification',
                      ),
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          TextButton(
            onPressed: () {
              ref.read(authNotifierProvider.notifier).clearError();
              setState(() => _emailSent = false);
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) {
                  _emailFocusNode.requestFocus();
                }
              });
            },
            child: Text(
              AppLocalizations.tr(
                ref.watch(languageProvider),
                'auth_verify_change_email',
              ),
              style: GoogleFonts.inter(
                color: _brandBrown,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
// Ã¢â€â‚¬Ã¢â€â‚¬ LIQUID GOOEY STRETCH PAINTER Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
// Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬Ã¢â€â‚¬
class LiquidIndicatorPainter extends CustomPainter {
  final int fromIndex;
  final int toIndex;
  final double progress;
  final double tabWidth;

  LiquidIndicatorPainter({
    required this.fromIndex,
    required this.toIndex,
    required this.progress,
    required this.tabWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Calculate horizontal anchors
    final double fromCenterX = (fromIndex * tabWidth) + (tabWidth / 2);
    final double toCenterX = (toIndex * tabWidth) + (tabWidth / 2);

    // Liquid velocity-based center interpolation
    final double currentCenterX = ui.lerpDouble(
      fromCenterX,
      toCenterX,
      progress,
    )!;

    final double blobWidth = tabWidth * 0.94;
    final double blobHeight = size.height * 0.90;

    // Fluid liquid stretch: snappy mid-air stretch (peak at progress = 0.5)
    final double stretchFactor = math.sin(progress * math.pi);
    final double dynamicWidth =
        blobWidth + (stretchFactor * 16 * (fromIndex - toIndex).abs());

    final Rect blobRect = Rect.fromCenter(
      center: Offset(currentCenterX, size.height / 2),
      width: dynamicWidth,
      height: blobHeight,
    );

    final RRect roundedBlob = RRect.fromRectAndRadius(
      blobRect,
      const Radius.circular(14),
    );

    // 2. Base Rich Chocolate Liquid Gradient (Direct GPU Shader)
    final Paint liquidPaint = Paint()
      ..shader = ui.Gradient.linear(
        Offset(blobRect.left, blobRect.top),
        Offset(blobRect.right, blobRect.bottom),
        [
          const Color(0xFF5A3A1F), // Rich warm chocolate top
          const Color(0xFF3D2512), // Deep dark chocolate bottom
        ],
      )
      ..style = PaintingStyle.fill;

    canvas.drawRRect(roundedBlob, liquidPaint);

    // 3. Crisp Liquid Top Border Highlight (Zero-cost hardware line)
    final Paint borderPaint = Paint()
      ..color = const Color(0xFFFFF2BD).withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    canvas.drawRRect(roundedBlob, borderPaint);
  }

  @override
  bool shouldRepaint(covariant LiquidIndicatorPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.fromIndex != fromIndex ||
        oldDelegate.toIndex != toIndex;
  }
}
