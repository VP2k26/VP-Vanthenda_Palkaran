import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../../core/localization/localization_provider.dart';
import '../../../../../core/routing/app_routes.dart';
import '../../../../../core/validators/email_typo_banner.dart';
import '../../../../../core/validators/email_typo_detector.dart';
import '../../../../../core/validators/email_validator.dart';
import '../../../../../core/validators/mobile_validator.dart';
import '../../../../../core/widgets/customer_scaffold.dart';
import '../../../../manager_portal/presentation/providers/operating_mode_provider.dart';
import '../../providers/customer_profile_provider.dart';
import '../../providers/customer_vendor_provider.dart';

class CustomerProfileScreen extends ConsumerStatefulWidget {
  const CustomerProfileScreen({super.key});

  @override
  ConsumerState<CustomerProfileScreen> createState() =>
      _CustomerProfileScreenState();
}

class _CustomerProfileScreenState extends ConsumerState<CustomerProfileScreen> {
  static const Color _bg = Color(0xFFFAF6EE);
  static const Color _surface = Color(0xEAFFFBEA);
  static const Color _darkBrown = Color(0xFF3D2314);
  static const Color _subText = Color(0xFF6E5647);
  static const Color _border = Color(0xFFE8DFC8);
  static const Color _goldAccent = Color(0xFFFFF3AB);

  final _profileFormKey = GlobalKey<FormState>();
  final _phoneFieldKey = GlobalKey<FormFieldState<String>>();
  final _emailFieldKey = GlobalKey<FormFieldState<String>>();
  final _phoneFocusNode = FocusNode();
  final _emailFocusNode = FocusNode();
  final _typoTracker = EmailTypoTracker();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _gateNoteCtrl;

  bool _savedRecently = false;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(customerProfileProvider);
    _nameCtrl = TextEditingController(text: profile.fullName);
    _phoneCtrl = TextEditingController(text: profile.phone);
    _emailCtrl = TextEditingController(text: profile.email);
    _addressCtrl = TextEditingController(text: profile.address);
    _gateNoteCtrl = TextEditingController(text: profile.gateNote);

    _emailCtrl.addListener(() {
      _typoTracker.evaluate(_emailCtrl.text);
      if (mounted) setState(() {});
    });
    _phoneFocusNode.addListener(() {
      if (!_phoneFocusNode.hasFocus && _phoneCtrl.text.trim().isNotEmpty) {
        _phoneFieldKey.currentState?.validate();
      }
    });
    _emailFocusNode.addListener(() {
      if (!_emailFocusNode.hasFocus && _emailCtrl.text.trim().isNotEmpty) {
        _emailFieldKey.currentState?.validate();
        setState(() => _typoTracker.evaluate(_emailCtrl.text));
      }
    });
  }

  @override
  void dispose() {
    _phoneFocusNode.dispose();
    _emailFocusNode.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    _gateNoteCtrl.dispose();
    super.dispose();
  }

  Future<void> _makePhoneCall(String phone) async {
    HapticFeedback.lightImpact();
    final clean = phone.replaceAll(RegExp(r'\D'), '');
    final uri = Uri(scheme: 'tel', path: clean);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  void _saveProfile() {
    HapticFeedback.mediumImpact();
    if (!(_profileFormKey.currentState?.validate() ?? true)) {
      if (_phoneFieldKey.currentState?.hasError ?? false) {
        _phoneFocusNode.requestFocus();
      } else if (_emailFieldKey.currentState?.hasError ?? false) {
        _emailFocusNode.requestFocus();
      }
      return;
    }

    _typoTracker.evaluate(_emailCtrl.text);
    if (_typoTracker.hasUnacknowledgedSuggestion) {
      setState(() {
        _typoTracker.requiresAcknowledgement = true;
      });
      _emailFocusNode.requestFocus();
      return;
    }

    FocusScope.of(context).unfocus();
    final normalizedPhone =
        AppMobileValidator.normalizeToE164(_phoneCtrl.text) ??
        _phoneCtrl.text.trim();
    final normalizedEmail =
        AppEmailValidator.validate(_emailCtrl.text).normalizedValue ??
        _emailCtrl.text.trim();
    ref
        .read(customerProfileProvider.notifier)
        .updateProfile(
          fullName: _nameCtrl.text.trim(),
          phone: normalizedPhone,
          email: normalizedEmail,
          address: _addressCtrl.text.trim(),
          gateNote: _gateNoteCtrl.text.trim(),
          gender: ref.read(customerProfileProvider).gender,
        );
    setState(() => _savedRecently = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _savedRecently = false);
    });
  }

  void _showSubscriptionSheet(
    BuildContext context,
    BusinessProfileState businessProfile,
  ) {
    HapticFeedback.selectionClick();
    final sub = ref.read(customerSubscriptionProvider);
    final isTeamMode = !businessProfile.isSolo;
    final dairyName = sub.vendor.dairyName;
    final ownerName = sub.vendor.ownerName;
    final vendorPhone = sub.vendor.phone;
    final quotaParts = <String>[
      if (sub.morningQty > 0) '${sub.morningQty.toStringAsFixed(1)}L Morning',
      if (sub.eveningQty > 0) '${sub.eveningQty.toStringAsFixed(1)}L Evening',
    ];
    final quotaText = quotaParts.isEmpty
        ? '1.5L Morning'
        : quotaParts.join(' â€¢ ');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            left: 20,
            right: 20,
            top: 12,
          ),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: const Color(0x334A2E18),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _goldAccent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.water_drop_rounded,
                        color: _darkBrown,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Active Milk Subscription',
                            style: GoogleFonts.fraunces(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: _darkBrown,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Daily plan & assigned dairy team',
                            style: GoogleFonts.outfit(
                              fontSize: 11.5,
                              color: _subText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      constraints: const BoxConstraints(
                        minWidth: 34,
                        minHeight: 34,
                      ),
                      padding: EdgeInsets.zero,
                      icon: const Icon(
                        Icons.close_rounded,
                        color: _darkBrown,
                        size: 20,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Plan Summary
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _bg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: _border),
                  ),
                  child: Column(
                    children: [
                      _buildModalRow('Daily Quota', quotaText),
                      const Divider(height: 14, color: _border),
                      _buildModalRow(
                        'Milk Variety',
                        '${sub.milkVariety} (â‚¹${sub.activeRate.toStringAsFixed(0)}/L)',
                      ),
                      const Divider(height: 14, color: _border),
                      _buildModalRow('Dairy Vendor', '$dairyName ($ownerName)'),
                      if (isTeamMode) ...[
                        const Divider(height: 14, color: _border),
                        _buildModalRow(
                          'Paalkaran',
                          '${sub.vendor.assignedPaalkaran} (${sub.vendor.area})',
                        ),
                      ],
                      const Divider(height: 14, color: _border),
                      _buildModalRow('Plan Status', sub.status),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _darkBrown,
                          side: const BorderSide(color: _border),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.call_outlined, size: 16),
                        label: Text(
                          'Call Vendor',
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: () => _makePhoneCall(vendorPhone),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _darkBrown,
                          foregroundColor: _surface,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(
                          Icons.calendar_month_rounded,
                          size: 16,
                        ),
                        label: Text(
                          'Milk Card',
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          context.push(AppRoutes.customerMilkCard);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: _darkBrown,
                      side: const BorderSide(color: _darkBrown, width: 1.2),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                    label: Text(
                      'Switch / Find Another Dairy Vendor',
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(ctx);
                      context.push(
                        AppRoutes.customerSelectVendor,
                        extra: {'isSwitching': true},
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModalRow(String label, String value) {
    return Row(
      children: [
        Text(label, style: GoogleFonts.outfit(fontSize: 12, color: _subText)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: GoogleFonts.outfit(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: _darkBrown,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final businessProfile = ref.watch(businessProfileProvider);

    return CustomerScaffold(
      title: 'My Profile',
      titleIcon: Icons.person_outline_rounded,
      actions: [
        InkWell(
          onTap: _saveProfile,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _savedRecently ? _darkBrown : _surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _savedRecently ? _darkBrown : _border),
            ),
            child: Text(
              _savedRecently ? 'Saved' : 'Save',
              style: GoogleFonts.outfit(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: _savedRecently ? _surface : _darkBrown,
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        InkWell(
          onTap: () {
            HapticFeedback.lightImpact();
            context.push(AppRoutes.customerSettings);
          },
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: _surface,
              shape: BoxShape.circle,
              border: Border.all(color: _border),
            ),
            child: const Icon(
              Icons.settings_outlined,
              color: _darkBrown,
              size: 19,
            ),
          ),
        ),
      ],
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // â”€â”€ 1. Profile Hero Card (Avatar + Name + Verified Badge) â”€â”€
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: _border),
                boxShadow: [
                  BoxShadow(
                    color: _darkBrown.withValues(alpha: 0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Stack(
                    children: [
                      InkWell(
                        onTap: () {
                          HapticFeedback.selectionClick();
                          final current = ref
                              .read(customerProfileProvider)
                              .gender;
                          final next = current == CustomerGender.male
                              ? CustomerGender.female
                              : CustomerGender.male;
                          ref
                              .read(customerProfileProvider.notifier)
                              .setGender(next);
                        },
                        borderRadius: BorderRadius.circular(44),
                        child: Container(
                          width: 88,
                          height: 88,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _goldAccent,
                            border: Border.all(color: _darkBrown, width: 1.8),
                            boxShadow: [
                              BoxShadow(
                                color: _darkBrown.withValues(alpha: 0.08),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: ClipOval(
                            child: SvgPicture.asset(
                              ref
                                  .watch(customerProfileProvider)
                                  .profileSvgAsset,
                              fit: BoxFit.cover,
                              colorFilter: const ColorFilter.mode(
                                _darkBrown,
                                BlendMode.srcIn,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: _surface,
                            shape: BoxShape.circle,
                            border: Border.all(color: _darkBrown, width: 1.3),
                          ),
                          child: const Icon(
                            Icons.swap_horiz_rounded,
                            color: _darkBrown,
                            size: 15,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _nameCtrl.text.isNotEmpty ? _nameCtrl.text : 'Customer',
                    style: GoogleFonts.fraunces(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: _darkBrown,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: _bg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.verified_user_outlined,
                          size: 13,
                          color: _darkBrown,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Verified Customer',
                          style: GoogleFonts.outfit(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _darkBrown,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    ref.watch(customerProfileProvider).isFemale
                        ? 'ðŸ‘© Women Profile Avatar (Tap photo to switch)'
                        : 'ðŸ‘¨ Men Profile Avatar (Tap photo to switch)',
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: _subText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // â”€â”€ 2. Contact Information Card â”€â”€
            _buildSectionLabel('Contact Information'),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _border),
                boxShadow: [
                  BoxShadow(
                    color: _darkBrown.withValues(alpha: 0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Form(
                key: _profileFormKey,
                child: Column(
                  children: [
                    _buildEditableRow(
                      icon: Icons.person_outline_rounded,
                      label: 'Full Name',
                      controller: _nameCtrl,
                      onChanged: (_) => setState(() {}),
                    ),
                    const Divider(height: 20, color: _border),
                    _buildEditableRow(
                      fieldKey: _phoneFieldKey,
                      focusNode: _phoneFocusNode,
                      icon: Icons.phone_outlined,
                      label: 'Mobile Number',
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      inputFormatters: const [MobileInputFormatter()],
                      validator: (v) => AppMobileValidator.formValidator(
                        v,
                        ref.read(languageProvider),
                      ),
                    ),
                    const Divider(height: 20, color: _border),
                    _buildEditableRow(
                      fieldKey: _emailFieldKey,
                      focusNode: _emailFocusNode,
                      icon: Icons.mail_outline_rounded,
                      label: 'Email Address',
                      controller: _emailCtrl,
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
                        requiresAcknowledgement:
                            _typoTracker.requiresAcknowledgement,
                        onUseSuggested: () {
                          final suggested = _typoTracker.activeSuggestion!;
                          setState(() {
                            _emailCtrl.text = suggested;
                            _emailCtrl.selection = TextSelection.collapsed(
                              offset: suggested.length,
                            );
                            _typoTracker.evaluate(suggested);
                          });
                          _emailFieldKey.currentState?.validate();
                        },
                        onKeepOriginal: () {
                          setState(() {
                            _typoTracker.dismissCurrent(_emailCtrl.text);
                          });
                        },
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // â”€â”€ 3. Default Delivery Address Card â”€â”€
            _buildSectionLabel('Default Delivery Address'),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _border),
                boxShadow: [
                  BoxShadow(
                    color: _darkBrown.withValues(alpha: 0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                children: [
                  _buildEditableRow(
                    icon: Icons.home_outlined,
                    label: 'Doorstep Address',
                    controller: _addressCtrl,
                    maxLines: 2,
                  ),
                  const Divider(height: 20, color: _border),
                  _buildEditableRow(
                    icon: Icons.sticky_note_2_outlined,
                    label: 'Gate Drop Note',
                    controller: _gateNoteCtrl,
                    maxLines: 2,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // â”€â”€ 4. View Subscription CTA Button â”€â”€
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _darkBrown,
                  foregroundColor: _surface,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () =>
                    _showSubscriptionSheet(context, businessProfile),
                child: Text(
                  'View Subscription',
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: GoogleFonts.fraunces(
          fontSize: 15.5,
          fontWeight: FontWeight.w700,
          color: _darkBrown,
        ),
      ),
    );
  }

  Widget _buildEditableRow({
    Key? fieldKey,
    FocusNode? focusNode,
    required IconData icon,
    required String label,
    required TextEditingController controller,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
    ValueChanged<String>? onChanged,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Icon(icon, size: 19, color: _darkBrown),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.outfit(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: _subText,
                ),
              ),
              const SizedBox(height: 2),
              TextFormField(
                key: fieldKey,
                focusNode: focusNode,
                controller: controller,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                onTapOutside: (_) =>
                    FocusManager.instance.primaryFocus?.unfocus(),
                keyboardType: keyboardType,
                maxLines: maxLines,
                inputFormatters: inputFormatters,
                validator: validator,
                onChanged: onChanged,
                style: GoogleFonts.outfit(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: _darkBrown,
                ),
                decoration: const InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 4),
                  border: InputBorder.none,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
