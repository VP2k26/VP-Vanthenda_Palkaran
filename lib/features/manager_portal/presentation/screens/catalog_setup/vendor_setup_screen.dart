import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../../core/geospatial/geo_distance.dart';
import '../../../../../core/geospatial/locality_models.dart';
import '../../../../../core/localization/app_localizations.dart';
import '../../../../../core/localization/localization_provider.dart';
import '../../../../../core/routing/app_routes.dart';
import '../../../../../core/validators/email_typo_banner.dart';
import '../../../../../core/validators/email_typo_detector.dart';
import '../../../../../core/validators/email_validator.dart';
import '../../../../../core/validators/mobile_validator.dart';
import '../../../../../core/widgets/gradient_background.dart';
import '../../../../../core/widgets/manager_scaffold.dart';
import '../../../../auth/presentation/providers/auth_provider.dart';
import '../../providers/operating_mode_provider.dart';
import '../../providers/vendor_location_provider.dart';
import '../../widgets/locality_selection_sheet.dart';
import '../../widgets/shop_location_picker_sheet.dart';

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
// VendorSetupScreen â€” 3-Step Onboarding Wizard for New Managers
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class VendorSetupScreen extends ConsumerStatefulWidget {
  final bool returnToSignup;

  const VendorSetupScreen({super.key, this.returnToSignup = false});

  @override
  ConsumerState<VendorSetupScreen> createState() => _VendorSetupScreenState();
}

class _VendorSetupScreenState extends ConsumerState<VendorSetupScreen>
    with TickerProviderStateMixin {
  final _pageController = PageController();
  int _currentStep = 0;
  bool _isLoading = false;

  // â”€â”€ Form Keys per step â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  final _step1Key = GlobalKey<FormState>();
  final _step2Key = GlobalKey<FormState>();
  final _step3Key = GlobalKey<FormState>();

  // â”€â”€ Section 1: Personal Profile â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  final _ownerNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _ownerNameFocusNode = FocusNode();
  final _emailFocusNode = FocusNode();
  final _phoneFocusNode = FocusNode();
  final _ownerNameFieldKey = GlobalKey<FormFieldState<String>>();
  final _emailFieldKey = GlobalKey<FormFieldState<String>>();
  final _phoneFieldKey = GlobalKey<FormFieldState<String>>();
  final _typoTracker = EmailTypoTracker();
  Gender _gender = Gender.male;
  String _language = 'Tamil';

  // â”€â”€ Section 2: Business Details â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  final _dairyNameCtrl = TextEditingController();
  BusinessType _businessType = BusinessType.soleProprietor;
  final _addressCtrl = TextEditingController();
  final _routeAreaCtrl = TextEditingController();
  TimeOfDay _workFrom = const TimeOfDay(hour: 5, minute: 0);
  TimeOfDay _workTo = const TimeOfDay(hour: 9, minute: 0);
  TimeOfDay _eveningFrom = const TimeOfDay(hour: 16, minute: 30);
  TimeOfDay _eveningTo = const TimeOfDay(hour: 19, minute: 30);
  final List<bool> _deliveryDays = List.filled(7, true);
  BusinessOperatingMode _operatingMode = BusinessOperatingMode.solo;
  final _fssaiCtrl = TextEditingController();
  final _gstCtrl = TextEditingController();

  // â”€â”€ Section 3: Products, Rates & Payments â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  double _cowRate = 54.0;
  double _buffaloRate = 64.0;
  final List<Map<String, dynamic>> _extraMilks = [];
  final List<String> _allPackSizes = ['250ml', '500ml', '1L', '2L'];
  final List<bool> _packSelected = [false, true, true, false];
  double _minOrder = 0.5;
  final _upiCtrl = TextEditingController();
  PaymentCycle _paymentCycle = PaymentCycle.monthly;
  bool _lateReminder = true;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(businessProfileProvider);
    if (profile.ownerName.isNotEmpty) _ownerNameCtrl.text = profile.ownerName;
    if (profile.email.isNotEmpty) _emailCtrl.text = profile.email;
    if (profile.phone.isNotEmpty) _phoneCtrl.text = profile.phone;
    if (profile.age != null) _ageCtrl.text = profile.age.toString();
    if (profile.dairyName.isNotEmpty) _dairyNameCtrl.text = profile.dairyName;
    if (profile.address.isNotEmpty) _addressCtrl.text = profile.address;
    if (profile.routeArea.isNotEmpty) _routeAreaCtrl.text = profile.routeArea;
    if (profile.upiId.isNotEmpty) _upiCtrl.text = profile.upiId;
    _gender = profile.gender;
    _language = profile.preferredLanguage;
    _businessType = profile.businessType;
    _operatingMode = profile.operatingMode;
    _cowRate = profile.cowMilkRate;
    _buffaloRate = profile.buffaloMilkRate;
    _minOrder = profile.minOrderLiters;
    _paymentCycle = profile.paymentCycle;
    _lateReminder = profile.latePaymentReminder;

    _emailCtrl.addListener(() {
      _typoTracker.evaluate(_emailCtrl.text);
      if (mounted) setState(() {});
    });
    _ownerNameFocusNode.addListener(() {
      if (!_ownerNameFocusNode.hasFocus &&
          _ownerNameCtrl.text.trim().isNotEmpty) {
        _ownerNameFieldKey.currentState?.validate();
      }
    });
    _emailFocusNode.addListener(() {
      if (!_emailFocusNode.hasFocus && _emailCtrl.text.trim().isNotEmpty) {
        _emailFieldKey.currentState?.validate();
        setState(() => _typoTracker.evaluate(_emailCtrl.text));
      }
    });
    _phoneFocusNode.addListener(() {
      if (!_phoneFocusNode.hasFocus && _phoneCtrl.text.trim().isNotEmpty) {
        _phoneFieldKey.currentState?.validate();
      }
    });

    Future.microtask(() async {
      await ref.read(vendorLocationProvider.notifier).loadFromCache();
      if (!mounted) return;
      final profile = ref.read(businessProfileProvider);
      ref
          .read(vendorLocationProvider.notifier)
          .hydrateFromProfileIfNeeded(
            latitude: profile.latitude,
            longitude: profile.longitude,
            address: profile.address,
            city: profile.city,
            pincode: profile.pincode,
            deliveryRadiusKm: profile.deliveryRadiusKm,
          );
      final geo = ref.read(vendorLocationProvider);
      if (geo.shopAddress.isNotEmpty && _addressCtrl.text.trim().isEmpty) {
        _addressCtrl.text = geo.shopAddress;
      }
      if (geo.selectedLocalities.isNotEmpty) {
        _routeAreaCtrl.text = geo.selectedLocalities
            .map((e) => e.name)
            .join(', ');
      }
    });
  }

  // â”€â”€ Theme â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  static const Color _dark = Color(0xFF4A2E18);
  static const Color _mid = Color(0xFF7C5329);
  static const Color _cardBg = Color(0xFFFFFDF7);
  static const Color _gold = Color(0xFFF0DFB2);

  final List<String> _stepTitles = [
    'Personal Profile',
    'Business Details',
    'Products & Payments',
  ];
  final List<IconData> _stepIcons = [
    Icons.person_rounded,
    Icons.storefront_rounded,
    Icons.water_drop_rounded,
  ];

  @override
  void dispose() {
    _pageController.dispose();
    _ownerNameFocusNode.dispose();
    _emailFocusNode.dispose();
    _phoneFocusNode.dispose();
    _ownerNameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _ageCtrl.dispose();
    _dairyNameCtrl.dispose();
    _addressCtrl.dispose();
    _routeAreaCtrl.dispose();
    _fssaiCtrl.dispose();
    _gstCtrl.dispose();
    _upiCtrl.dispose();
    super.dispose();
  }

  // â”€â”€ Navigation helpers â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  void _nextStep() {
    final keys = [_step1Key, _step2Key, _step3Key];
    if (!keys[_currentStep].currentState!.validate()) {
      if (_currentStep == 0) {
        if (_ownerNameFieldKey.currentState?.hasError ?? false) {
          _ownerNameFocusNode.requestFocus();
        } else if (_emailFieldKey.currentState?.hasError ?? false) {
          _emailFocusNode.requestFocus();
        } else if (_phoneFieldKey.currentState?.hasError ?? false) {
          _phoneFocusNode.requestFocus();
        }
      }
      return;
    }
    if (_currentStep == 0) {
      _typoTracker.evaluate(_emailCtrl.text);
      if (_typoTracker.hasUnacknowledgedSuggestion) {
        setState(() {
          _typoTracker.requiresAcknowledgement = true;
        });
        _emailFocusNode.requestFocus();
        return;
      }
    }
    if (_currentStep == 1 && !_deliveryDays.any((d) => d)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one delivery day.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (_currentStep == 2 && !_packSelected.any((p) => p)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one pack size.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    HapticFeedback.lightImpact();
    if (_currentStep < 2) {
      setState(() => _currentStep++);
      _pageController.animateToPage(
        _currentStep,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeInOutCubic,
      );
    } else {
      _onFinish();
    }
  }

  void _prevStep() {
    if (_currentStep == 1 && !_deliveryDays.any((d) => d)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one delivery day.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (_currentStep == 2 && !_packSelected.any((p) => p)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one pack size.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    HapticFeedback.lightImpact();
    if (_currentStep > 0) {
      setState(() => _currentStep--);
      _pageController.animateToPage(
        _currentStep,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  Future<void> _openShopLocationPicker() async {
    final geo = ref.read(vendorLocationProvider);
    final res = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ShopLocationPickerSheet(
        initialLatitude: geo.shopLatitude,
        initialLongitude: geo.shopLongitude,
        initialRadiusKm: geo.deliveryRadiusKm,
      ),
    );
    if (res == null || !mounted) return;
    final addr = res['address'] as ShopLocationAddress?;
    final radiusKm = res['radiusKm'] as int? ?? 5;
    if (addr == null) return;

    _addressCtrl.text = addr.formattedAddress;
    if (kDebugMode) {
      debugPrint('[UI] Address controller updated');
    }
    await ref.read(vendorLocationProvider.notifier).confirmShopLocation(addr);
    await ref
        .read(vendorLocationProvider.notifier)
        .setDeliveryRadius(radiusKm, removeOutOfRadius: true);
    if (!mounted) return;
    final updatedGeo = ref.read(vendorLocationProvider);
    final routeNames = updatedGeo.selectedLocalities
        .map((e) => e.name)
        .join(', ');
    if (routeNames.isNotEmpty) {
      _routeAreaCtrl.text = routeNames;
    }
    // Keep BusinessProfileState in sync immediately so step navigation preserves it
    final currentProfile = ref.read(businessProfileProvider);
    ref
        .read(businessProfileProvider.notifier)
        .updateProfile(
          currentProfile.copyWith(
            address: addr.formattedAddress,
            latitude: addr.latitude,
            longitude: addr.longitude,
            city: addr.city,
            pincode: addr.pincode,
            deliveryRadiusKm: radiusKm,
            routeArea: _routeAreaCtrl.text.trim(),
            selectedLocalities: updatedGeo.selectedLocalities,
          ),
        );
    setState(() {});
  }

  Future<void> _openLocalitySelectionSheet() async {
    final geo = ref.read(vendorLocationProvider);
    if (!geo.hasConfirmedLocation) {
      await _openShopLocationPicker();
      return;
    }
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const LocalitySelectionSheet(),
    );
    if (!mounted) return;
    final updated = ref.read(vendorLocationProvider);
    _routeAreaCtrl.text = updated.selectedLocalities
        .map((e) => e.name)
        .join(', ');
    setState(() {});
    if (confirmed == true) {
      final lang = ref.read(languageProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.tr(lang, 'geo_localities_saved')),
          backgroundColor: const Color(0xFF2E7D32),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _buildAddressAndLocalityFields() {
    final geo = ref.watch(vendorLocationProvider);
    final lang = ref.watch(languageProvider);
    final selected = geo.selectedLocalities;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _field(
          ctrl: _addressCtrl,
          label: 'Shop / Dairy Address',
          hint: 'Full address with pincode',
          icon: Icons.location_on_rounded,
          maxLines: 2,
          onChanged: (v) {
            if (geo.hasConfirmedLocation &&
                v.trim() != geo.shopAddress.trim()) {
              ref
                  .read(vendorLocationProvider.notifier)
                  .markAddressEditedManually(v);
            }
          },
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: _openShopLocationPicker,
            icon: Icon(
              geo.hasConfirmedLocation
                  ? Icons.edit_location_alt_rounded
                  : Icons.add_location_alt_rounded,
              size: 18,
              color: _dark,
            ),
            label: Text(
              geo.hasConfirmedLocation
                  ? '${AppLocalizations.tr(lang, 'geo_pick_on_map')} (${geo.shopLatitude!.toStringAsFixed(4)}, ${geo.shopLongitude!.toStringAsFixed(4)})'
                  : AppLocalizations.tr(lang, 'geo_pick_location_title'),
              style: GoogleFonts.outfit(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: _dark,
              ),
            ),
            style: OutlinedButton.styleFrom(
              backgroundColor: const Color(0xFFFFF3AB).withValues(alpha: 0.7),
              side: const BorderSide(color: _gold),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
        if (geo.addressEditedAfterPin) ...[
          const SizedBox(height: 6),
          Text(
            AppLocalizations.tr(lang, 'geo_reconfirm_needed'),
            style: GoogleFonts.outfit(
              fontSize: 11.5,
              color: const Color(0xFFB45309),
              fontWeight: FontWeight.w500,
            ),
          ),
        ] else if (geo.hasConfirmedLocation) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.check_circle_outline_rounded,
                size: 15,
                color: Color(0xFF2E7D32),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  AppLocalizations.tr(lang, 'geo_address_confirmed'),
                  style: GoogleFonts.outfit(
                    fontSize: 11.5,
                    color: const Color(0xFF2E7D32),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 14),
        // Delivery Locality & Radius Selector
        InkWell(
          onTap: _openLocalitySelectionSheet,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _gold.withValues(alpha: 0.85)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.map_rounded, color: _mid, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        AppLocalizations.tr(lang, 'geo_select_localities'),
                        style: GoogleFonts.outfit(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: _dark,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _dark,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${geo.deliveryRadiusKm} km',
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(Icons.chevron_right_rounded, color: _mid),
                  ],
                ),
                if (geo.isLoadingLocalities) ...[
                  const SizedBox(height: 8),
                  const LinearProgressIndicator(
                    minHeight: 3,
                    color: _dark,
                    backgroundColor: _gold,
                  ),
                ] else if (selected.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final loc in selected)
                        Chip(
                          label: Text(
                            '${loc.name} · ${GeoDistance.formatKm(loc.distanceMeters)}',
                            style: GoogleFonts.outfit(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: _dark,
                            ),
                          ),
                          deleteIcon: const Icon(Icons.close, size: 14),
                          onDeleted: () {
                            ref
                                .read(vendorLocationProvider.notifier)
                                .toggleLocality(loc.id);
                          },
                          backgroundColor: const Color(0xFFFFF3AB),
                          side: const BorderSide(color: _gold),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                ] else if (_routeAreaCtrl.text.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    _routeAreaCtrl.text.trim(),
                    style: GoogleFonts.outfit(fontSize: 12.5, color: _mid),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _onFinish() async {
    setState(() => _isLoading = true);
    final selectedPacks = [
      for (int i = 0; i < _allPackSizes.length; i++)
        if (_packSelected[i]) _allPackSizes[i],
    ];
    final normalizedEmail =
        AppEmailValidator.validate(_emailCtrl.text).normalizedValue ??
        _emailCtrl.text.trim();
    final normalizedPhone =
        AppMobileValidator.normalizeToE164(_phoneCtrl.text) ??
        _phoneCtrl.text.trim();
    final geo = ref.read(vendorLocationProvider);
    final routeAreaText = geo.selectedLocalities.isNotEmpty
        ? geo.selectedLocalities.map((e) => e.name).join(', ')
        : _routeAreaCtrl.text.trim();
    final updatedProfile = BusinessProfileState(
      ownerName: _ownerNameCtrl.text.trim(),
      email: normalizedEmail,
      phone: normalizedPhone,
      age: int.tryParse(_ageCtrl.text.trim()),
      gender: _gender,
      preferredLanguage: _language,
      dairyName: _dairyNameCtrl.text.trim(),
      businessType: _businessType,
      address: _addressCtrl.text.trim(),
      routeArea: routeAreaText,
      latitude: geo.shopLatitude,
      longitude: geo.shopLongitude,
      deliveryRadiusKm: geo.deliveryRadiusKm,
      city: geo.city,
      pincode: geo.pincode,
      selectedLocalities: geo.selectedLocalities,
      workingHoursFrom: _workFrom.format(context),
      workingHoursTo: _workTo.format(context),
      eveningHoursFrom: _eveningFrom.format(context),
      eveningHoursTo: _eveningTo.format(context),
      deliveryDays: [
        for (int i = 0; i < 7; i++)
          if (_deliveryDays[i]) i,
      ],
      operatingMode: _operatingMode,
      fssaiLicense: _fssaiCtrl.text.trim(),
      gstNumber: _gstCtrl.text.trim(),
      cowMilkRate: _cowRate,
      buffaloMilkRate: _buffaloRate,
      extraMilkTypes: _extraMilks,
      packSizes: selectedPacks,
      minOrderLiters: _minOrder,
      upiId: _upiCtrl.text.trim(),
      paymentCycle: _paymentCycle,
      latePaymentReminder: _lateReminder,
    );
    bool synced = true;
    if (widget.returnToSignup) {
      ref.read(businessProfileProvider.notifier).updateProfile(updatedProfile);
      await ref
          .read(vendorProfileRepositoryProvider)
          .savePendingProfileForEmail(normalizedEmail, updatedProfile);
    } else {
      synced = await ref
          .read(businessProfileProvider.notifier)
          .saveAndSyncProfile(updatedProfile);
    }
    await Future.delayed(const Duration(milliseconds: 250));
    if (mounted) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            synced
                ? 'Profile saved! Configured as ${_operatingMode == BusinessOperatingMode.solo ? "Solo Milkman" : "Multi-Staff Team"}.'
                : 'Saved locally, but could not sync to the database. Please check your connection/login and tap Complete Setup again.',
          ),
          backgroundColor: synced
              ? const Color(0xFF2E7D32)
              : const Color(0xFFB45309),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
      if (widget.returnToSignup) {
        Navigator.of(context).pop(true);
      } else if (synced) {
        context.go(AppRoutes.dashboard);
      }
    }
  }

  bool get _isManagerAuthenticated {
    if (widget.returnToSignup) return false;
    try {
      return ref.read(authRepositoryProvider).isAuthenticated;
    } catch (_) {
      return false;
    }
  }

  void _onSkip() {
    if (_currentStep == 1 && !_deliveryDays.any((d) => d)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one delivery day.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (_currentStep == 2 && !_packSelected.any((p) => p)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one pack size.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    HapticFeedback.lightImpact();
    if (widget.returnToSignup) {
      Navigator.of(context).pop(false);
      return;
    }
    if (!_isManagerAuthenticated) {
      context.go(AppRoutes.login);
      return;
    }
    ref
        .read(businessProfileProvider.notifier)
        .updateProfile(const BusinessProfileState());
    context.go(AppRoutes.dashboard);
  }

  // â”€â”€ Build â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  @override
  Widget build(BuildContext context) {
    final showManagerNav = _isManagerAuthenticated;
    return Scaffold(
      backgroundColor: Colors.transparent,
      bottomNavigationBar: showManagerNav
          ? const ManagerBottomNavBar(currentIndex: 3)
          : null,
      body: GradientBackground(
        textureOpacity: 0.3,
        child: Stack(
          children: [
            // Top-right grass, leaves & milk cans SVG accent (0.5 opacity)
            Positioned(
              top: 0,
              right: 0,
              child: IgnorePointer(
                child: Opacity(
                  opacity: 1,
                  child: SvgPicture.asset(
                    'assets/svg_file/milk_can_grass_top.svg',
                    width: 170,
                    height: 115,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
            // Bottom rolling green hills & grass blades SVG (0.5 opacity)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: IgnorePointer(
                child: Opacity(
                  opacity: 1,
                  child: SvgPicture.asset(
                    'assets/svg_file/hills_grass_bottom.svg',
                    height: 76,
                    fit: BoxFit.fill,
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  _buildHeader(),
                  _buildStepIndicator(),
                  Expanded(
                    child: PageView(
                      controller: _pageController,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [_buildStep1(), _buildStep2(), _buildStep3()],
                    ),
                  ),
                  _buildBottomBar(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // â”€â”€ Header â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  Widget _buildHeader() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 14, 20, 6),
          child: Row(
            children: [
              if (widget.returnToSignup) ...[
                IconButton(
                  onPressed: _onSkip,
                  tooltip: 'Back',
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: _dark,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 4),
              ] else
                const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3AB).withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _gold, width: 1),
                ),
                child: const Icon(
                  Icons.storefront_rounded,
                  color: _dark,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Milk Booth Setup',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.fraunces(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: _dark,
                      ),
                    ),
                    Text(
                      'Step ${_currentStep + 1} of 3 — ${_stepTitles[_currentStep]}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: _mid,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              if (!widget.returnToSignup)
                TextButton.icon(
                  onPressed: _onSkip,
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(
                      0xFFFAF6EE,
                    ).withValues(alpha: 0.85),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(
                        color: Color(0x444A2E18),
                        width: 0.8,
                      ),
                    ),
                  ),
                  icon: const Icon(
                    Icons.fast_forward_rounded,
                    size: 15,
                    color: _dark,
                  ),
                  label: Text(
                    'Skip',
                    style: GoogleFonts.outfit(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _dark,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // â”€â”€ Step Indicator â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  Widget _buildStepIndicator() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (int i = 0; i < 3; i++) ...[
                Builder(
                  builder: (_) {
                    final done = i < _currentStep;
                    final active = i == _currentStep;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: active ? 42 : 34,
                      height: active ? 42 : 34,
                      decoration: BoxDecoration(
                        color: done
                            ? const Color(0xFF2E7D32)
                            : active
                            ? _dark
                            : const Color(0xFFFFF8DC),
                        borderRadius: BorderRadius.circular(21),
                        border: !done && !active
                            ? Border.all(color: _gold, width: 1.5)
                            : null,
                        boxShadow: active
                            ? [
                                BoxShadow(
                                  color: _dark.withValues(alpha: 0.3),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ]
                            : null,
                      ),
                      child: Center(
                        child: done
                            ? const Icon(
                                Icons.check,
                                color: Colors.white,
                                size: 17,
                              )
                            : Icon(
                                _stepIcons[i],
                                color: active ? Colors.white : _dark,
                                size: active ? 20 : 17,
                              ),
                      ),
                    );
                  },
                ),
                if (i < 2)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 400),
                        height: 3,
                        decoration: BoxDecoration(
                          color: i < _currentStep
                              ? const Color(0xFF2E7D32)
                              : const Color(0xFFFFF3AB),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // â”€â”€ Bottom Navigation Bar â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  Widget _buildBottomBar() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          decoration: BoxDecoration(
            color: Colors.transparent,
            border: Border(
              top: BorderSide(color: _gold.withValues(alpha: 0.45), width: 1),
            ),
          ),
          child: Row(
            mainAxisAlignment: _currentStep > 0
                ? MainAxisAlignment.spaceBetween
                : MainAxisAlignment.end,
            children: [
              if (_currentStep > 0) ...[
                OutlinedButton.icon(
                  onPressed: _prevStep,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _dark,
                    side: const BorderSide(
                      color: Color(0x664A2E18),
                      width: 1.2,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                  ),
                  icon: const Icon(Icons.arrow_back_rounded, size: 17),
                  label: Text(
                    'Back',
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Flexible(
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _nextStep,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _dark,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 3,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 13,
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                _currentStep < 2
                                    ? 'Next: ${_stepTitles[_currentStep + 1]}'
                                    : 'Complete Setup',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.outfit(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              _currentStep < 2
                                  ? Icons.arrow_forward_rounded
                                  : Icons.check_circle_outline_rounded,
                              size: 17,
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  // STEP 1: Personal Profile
  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

  Widget _buildStep1() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Form(
            key: _step1Key,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _sectionCard(
                  title: 'Who are you?',
                  subtitle: 'Your personal information.',
                  icon: Icons.person_rounded,
                  child: Column(
                    children: [
                      _field(
                        fieldKey: _ownerNameFieldKey,
                        focusNode: _ownerNameFocusNode,
                        ctrl: _ownerNameCtrl,
                        label: 'Full Name',
                        hint: 'e.g. Sundar Rajan',
                        icon: Icons.badge_rounded,
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Name required'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      _field(
                        fieldKey: _emailFieldKey,
                        focusNode: _emailFocusNode,
                        ctrl: _emailCtrl,
                        label: 'Email Address',
                        hint: 'e.g. sundar@gmail.com',
                        icon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        readOnly:
                            false, // set true when prefilling from Supabase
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
                      const SizedBox(height: 14),
                      _field(
                        fieldKey: _phoneFieldKey,
                        focusNode: _phoneFocusNode,
                        ctrl: _phoneCtrl,
                        label: 'Mobile Number',
                        hint: 'e.g. 9876543210',
                        icon: Icons.phone_rounded,
                        keyboardType: TextInputType.phone,
                        inputFormatters: const [MobileInputFormatter()],
                        validator: (v) => AppMobileValidator.formValidator(
                          v,
                          ref.read(languageProvider),
                        ),
                      ),
                      const SizedBox(height: 14),
                      _field(
                        ctrl: _ageCtrl,
                        label: 'Age',
                        hint: 'e.g. 35',
                        icon: Icons.cake_outlined,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Gender
                _sectionCard(
                  title: 'Gender',
                  subtitle: null,
                  icon: Icons.wc_rounded,
                  child: Row(
                    children: [
                      for (final g in Gender.values)
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _gender = g),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              margin: EdgeInsets.only(
                                right: g != Gender.values.last ? 8 : 0,
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: _gender == g
                                    ? _dark
                                    : Colors.white.withValues(alpha: 0.4),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: _gender == g ? _dark : _gold,
                                  width: 1,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    g == Gender.male
                                        ? Icons.male_rounded
                                        : g == Gender.female
                                        ? Icons.female_rounded
                                        : Icons.person_outline_rounded,
                                    size: 18,
                                    color: _gender == g ? Colors.white : _dark,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    g == Gender.male
                                        ? 'Male'
                                        : g == Gender.female
                                        ? 'Female'
                                        : 'Other',
                                    style: GoogleFonts.outfit(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: _gender == g
                                          ? Colors.white
                                          : _dark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  // STEP 2: Business Details
  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

  Widget _buildStep2() {
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Form(
            key: _step2Key,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Shop Info
                _sectionCard(
                  title: 'Dairy / Shop Info',
                  subtitle: 'Details about your milk business',
                  icon: Icons.storefront_rounded,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _field(
                        ctrl: _dairyNameCtrl,
                        label: 'Dairy / Shop Name',
                        hint: 'e.g. Sri Krishna Dairy',
                        icon: Icons.store_rounded,
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Shop name required'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      // Business Type
                      _label('Business Type'),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (final t in BusinessType.values)
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setState(() => _businessType = t),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  margin: EdgeInsets.only(
                                    right: t != BusinessType.values.last
                                        ? 8
                                        : 0,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _businessType == t
                                        ? _dark
                                        : Colors.white.withValues(alpha: 0.4),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: _businessType == t ? _dark : _gold,
                                      width: 1,
                                    ),
                                  ),
                                  child: Center(
                                    child: Text(
                                      t == BusinessType.soleProprietor
                                          ? 'Sole Proprietor'
                                          : t == BusinessType.partnership
                                          ? 'Partnership'
                                          : 'Company',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.outfit(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: _businessType == t
                                            ? Colors.white
                                            : _dark,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _buildAddressAndLocalityFields(),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Delivery Arrival Timings (vertical up-and-down layout)
                _sectionCard(
                  title: 'Delivery Arrival Timings',
                  subtitle: 'Set morning and evening milk \ndelivery times',
                  icon: Icons.schedule_rounded,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _label('Morning Shift'),
                      const SizedBox(height: 8),
                      _timePicker(
                        label: 'Start Time',
                        time: _workFrom,
                        onTap: () async {
                          final t = await showTimePicker(
                            context: context,
                            initialTime: _workFrom,
                          );
                          if (t != null) setState(() => _workFrom = t);
                        },
                      ),
                      const SizedBox(height: 8),
                      _timePicker(
                        label: 'End Time',
                        time: _workTo,
                        onTap: () async {
                          final t = await showTimePicker(
                            context: context,
                            initialTime: _workTo,
                          );
                          if (t != null) setState(() => _workTo = t);
                        },
                      ),
                      const SizedBox(height: 16),
                      _label('Evening Shift'),
                      const SizedBox(height: 8),
                      _timePicker(
                        label: 'Start Time',
                        time: _eveningFrom,
                        onTap: () async {
                          final t = await showTimePicker(
                            context: context,
                            initialTime: _eveningFrom,
                          );
                          if (t != null) setState(() => _eveningFrom = t);
                        },
                      ),
                      const SizedBox(height: 8),
                      _timePicker(
                        label: 'End Time',
                        time: _eveningTo,
                        onTap: () async {
                          final t = await showTimePicker(
                            context: context,
                            initialTime: _eveningTo,
                          );
                          if (t != null) setState(() => _eveningTo = t);
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Delivery Days (normal vertical checkbox list)
                _sectionCard(
                  title: 'Delivery Days',
                  subtitle: 'Select the days you deliver milk',
                  icon: Icons.calendar_month_rounded,
                  child: Column(
                    children: List.generate(7, (i) {
                      return CheckboxListTile(
                        value: _deliveryDays[i],
                        onChanged: (val) =>
                            setState(() => _deliveryDays[i] = val ?? false),
                        controlAffinity: ListTileControlAffinity.leading,
                        dense: true,
                        visualDensity: const VisualDensity(vertical: -2),
                        contentPadding: EdgeInsets.zero,
                        activeColor: _dark,
                        checkColor: Colors.white,
                        side: BorderSide(color: _mid.withValues(alpha: 0.6)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        title: Text(
                          days[i],
                          style: GoogleFonts.outfit(
                            fontSize: 13.5,
                            fontWeight: _deliveryDays[i]
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: _dark,
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 16),

                // Operating Model
                _sectionCard(
                  title: 'Operating Model',
                  subtitle: 'How do you run your deliveries?',
                  icon: Icons.hub_outlined,
                  child: Column(
                    children: [
                      _operatingCard(
                        mode: BusinessOperatingMode.solo,
                        icon: Icons.two_wheeler_rounded,
                        title: 'Solo Milkman',
                        subtitle:
                            'I deliver milk myself â€” single person operation.',
                        badgeLabel: 'Single Person',
                        badgeColor: const Color(0xFF2E7D32),
                        badgeBg: const Color(0xFFE8F5E9),
                      ),
                      const SizedBox(height: 10),
                      _operatingCard(
                        mode: BusinessOperatingMode.team,
                        icon: Icons.groups_rounded,
                        title: 'Multi-Staff Team',
                        subtitle:
                            'I have delivery boys â€” assign routes & track them from dashboard.',
                        badgeLabel: 'Team Mode',
                        badgeColor: const Color(0xFF1976D2),
                        badgeBg: const Color(0xFFE3F2FD),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Optional registrations
                _sectionCard(
                  title: 'Registrations (Optional)',
                  subtitle: 'FSSAI & GST if applicable',
                  icon: Icons.verified_outlined,
                  child: Column(
                    children: [
                      _field(
                        ctrl: _fssaiCtrl,
                        label: 'FSSAI License Number',
                        hint: 'Optional',
                        icon: Icons.card_membership_rounded,
                      ),
                      const SizedBox(height: 14),
                      _field(
                        ctrl: _gstCtrl,
                        label: 'GST Number',
                        hint: 'Optional',
                        icon: Icons.receipt_long_rounded,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
  // STEP 3: Products, Rates & Payments
  // â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•

  Widget _buildStep3() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Form(
            key: _step3Key,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Milk Rates (summary + Edit bottom sheet)
                _sectionCard(
                  title: 'Milk Rates (\u20B9 per Litre)',
                  subtitle:
                      'Set your default rates \u2014 you can change them anytime.',
                  icon: Icons.water_drop_rounded,
                  trailing: TextButton.icon(
                    onPressed: _openMilkRatesSheet,
                    style: TextButton.styleFrom(
                      foregroundColor: _dark,
                      backgroundColor: const Color(
                        0xFFFFF3AB,
                      ).withValues(alpha: 0.7),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: Text(
                      'Edit',
                      style: GoogleFonts.outfit(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  child: Column(
                    children: [
                      _rateSummaryRow(
                        emoji: '\u{1F404}',
                        label: 'Cow Milk',
                        bg: const Color(0xFFE8F5E9),
                        rate: _cowRate,
                      ),
                      const Divider(height: 18, color: Color(0x224A2E18)),
                      _rateSummaryRow(
                        emoji: '\u{1F403}',
                        label: 'Buffalo Milk',
                        bg: const Color(0xFFEDE7F6),
                        rate: _buffaloRate,
                      ),
                      for (int i = 0; i < _extraMilks.length; i++) ...[
                        const Divider(height: 18, color: Color(0x224A2E18)),
                        _rateSummaryRow(
                          emoji: '\u{1F95B}',
                          label: _extraMilks[i]['name'].toString(),
                          bg: const Color(0xFFFFF3E0),
                          rate: (_extraMilks[i]['rate'] as num).toDouble(),
                          onDelete: () =>
                              setState(() => _extraMilks.removeAt(i)),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Pack Sizes
                _sectionCard(
                  title: 'Pack Sizes Available',
                  subtitle: 'Which quantities do you offer?',
                  icon: Icons.local_drink_rounded,
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: List.generate(_allPackSizes.length, (i) {
                      return GestureDetector(
                        onTap: () => setState(
                          () => _packSelected[i] = !_packSelected[i],
                        ),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: _packSelected[i]
                                ? _dark
                                : const Color(0xFFECE4D6),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _allPackSizes[i],
                            style: GoogleFonts.outfit(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: _packSelected[i] ? Colors.white : _mid,
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 16),

                // Min Order
                _sectionCard(
                  title: 'Minimum Daily Order',
                  subtitle: 'Smallest quantity a customer can order per day',
                  icon: Icons.minimize_rounded,
                  child: Row(
                    children: [
                      _stepperBtn(
                        icon: Icons.remove,
                        onTap: () {
                          if (_minOrder > 0.25) {
                            setState(
                              () => _minOrder = double.parse(
                                (_minOrder - 0.25).toStringAsFixed(2),
                              ),
                            );
                          }
                        },
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            '${_minOrder.toStringAsFixed(2)} L',
                            style: GoogleFonts.fraunces(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: _dark,
                            ),
                          ),
                        ),
                      ),
                      _stepperBtn(
                        icon: Icons.add,
                        onTap: () {
                          if (_minOrder < 5.0) {
                            setState(
                              () => _minOrder = double.parse(
                                (_minOrder + 0.25).toStringAsFixed(2),
                              ),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Payments
                _sectionCard(
                  title: 'Payments & UPI',
                  subtitle: 'How customers will pay you',
                  icon: Icons.payment_rounded,
                  child: Column(
                    children: [
                      _field(
                        ctrl: _upiCtrl,
                        label: 'UPI ID',
                        hint: 'e.g. dairyname@okaxis or 9876543210@upi',
                        icon: Icons.qr_code_2_rounded,
                      ),
                      const SizedBox(height: 16),
                      _label('Payment Collection Cycle'),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          for (final c in PaymentCycle.values)
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setState(() => _paymentCycle = c),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  margin: EdgeInsets.only(
                                    right: c != PaymentCycle.values.last
                                        ? 8
                                        : 0,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _paymentCycle == c
                                        ? _dark
                                        : const Color(0xFFECE4D6),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Center(
                                    child: Text(
                                      c == PaymentCycle.daily
                                          ? 'Daily'
                                          : c == PaymentCycle.weekly
                                          ? 'Weekly'
                                          : 'Monthly',
                                      style: GoogleFonts.outfit(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: _paymentCycle == c
                                            ? Colors.white
                                            : _mid,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Late Payment Reminder',
                                  style: GoogleFonts.outfit(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: _dark,
                                  ),
                                ),
                                Text(
                                  'Notify customers with pending dues',
                                  style: GoogleFonts.outfit(
                                    fontSize: 12,
                                    color: _mid,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Switch.adaptive(
                            value: _lateReminder,
                            onChanged: (v) => setState(() => _lateReminder = v),
                            activeColor: _dark,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required String? subtitle,
    required IconData icon,
    required Widget child,
    Widget? trailing,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.65),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: _dark.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3AB).withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: _dark, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.fraunces(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _dark,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle,
                        style: GoogleFonts.outfit(fontSize: 11.5, color: _mid),
                      ),
                  ],
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing],
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _field({
    Key? fieldKey,
    FocusNode? focusNode,
    required TextEditingController ctrl,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    bool readOnly = false,
    List<TextInputFormatter>? inputFormatters,
    ValueChanged<String>? onChanged,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      key: fieldKey,
      focusNode: focusNode,
      controller: ctrl,
      onChanged: onChanged,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      readOnly: readOnly,
      keyboardType: keyboardType,
      maxLines: maxLines,
      inputFormatters: inputFormatters,
      validator: validator,
      style: GoogleFonts.outfit(fontSize: 14.5, color: _dark),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: _mid, size: 20),
        labelStyle: GoogleFonts.outfit(
          fontSize: 13,
          color: _mid,
          fontWeight: FontWeight.w500,
        ),
        hintStyle: GoogleFonts.outfit(
          fontSize: 13,
          color: _mid.withValues(alpha: 0.5),
        ),
        filled: true,
        fillColor: readOnly
            ? const Color(0xFFF5F0E8).withValues(alpha: 0.45)
            : Colors.white.withValues(alpha: 0.38),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: _gold.withValues(alpha: 0.7), width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: _gold.withValues(alpha: 0.7), width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: _dark.withValues(alpha: 0.6),
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red, width: 1),
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Text(
      text,
      style: GoogleFonts.outfit(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: _mid,
        letterSpacing: 0.4,
      ),
    );
  }

  Widget _timePicker({
    required String label,
    required TimeOfDay time,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.38),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _gold.withValues(alpha: 0.7), width: 1),
        ),
        child: Row(
          children: [
            const Icon(Icons.access_time_rounded, size: 18, color: _mid),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.outfit(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: _mid,
                ),
              ),
            ),
            Text(
              time.format(context),
              style: GoogleFonts.fraunces(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _dark,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: _mid,
            ),
          ],
        ),
      ),
    );
  }

  Widget _operatingCard({
    required BusinessOperatingMode mode,
    required IconData icon,
    required String title,
    required String subtitle,
    required String badgeLabel,
    required Color badgeColor,
    required Color badgeBg,
  }) {
    final selected = _operatingMode == mode;
    return GestureDetector(
      onTap: () => setState(() => _operatingMode = mode),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? _dark.withValues(alpha: 0.08)
              : Colors.white.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? _dark : _gold,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: selected ? _dark : const Color(0xFFFFF3AB),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                size: 22,
                color: selected ? Colors.white : _dark,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.outfit(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _dark,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          badgeLabel,
                          style: GoogleFonts.outfit(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: badgeColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: GoogleFonts.outfit(fontSize: 12, color: _mid),
                  ),
                ],
              ),
            ),
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: selected ? _dark : _mid,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }

  Widget _rateSummaryRow({
    required String emoji,
    required String label,
    required Color bg,
    required double rate,
    VoidCallback? onDelete,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(emoji, style: const TextStyle(fontSize: 18)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.outfit(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: _dark,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFECE4D6),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '\u20B9${rate.toStringAsFixed(0)} / L',
            style: GoogleFonts.fraunces(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _dark,
            ),
          ),
        ),
        if (onDelete != null) ...[
          const SizedBox(width: 4),
          IconButton(
            onPressed: onDelete,
            tooltip: 'Remove milk type',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
          ),
        ],
      ],
    );
  }

  void _openMilkRatesSheet() {
    double tempCow = _cowRate;
    double tempBuffalo = _buffaloRate;
    final tempExtras = _extraMilks
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final newNameCtrl = TextEditingController();
    double newRate = 50.0;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final mq = MediaQuery.of(ctx);
          final bottomInset = mq.viewInsets.bottom;
          return ConstrainedBox(
            constraints: BoxConstraints(maxHeight: mq.size.height * 0.85),
            child: Container(
              padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
              decoration: const BoxDecoration(
                color: _cardBg,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFD5C4A1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Edit Milk Rates & Types',
                            style: GoogleFonts.fraunces(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: _dark,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(sheetCtx),
                          icon: const Icon(Icons.close_rounded, color: _mid),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _rateTile(
                      emoji: '\u{1F404}',
                      label: 'Cow Milk',
                      color: const Color(0xFF2E7D32),
                      bg: const Color(0xFFE8F5E9),
                      rate: tempCow,
                      onChanged: (v) => setSheetState(() => tempCow = v),
                    ),
                    const Divider(height: 20, color: Color(0x224A2E18)),
                    _rateTile(
                      emoji: '\u{1F403}',
                      label: 'Buffalo Milk',
                      color: const Color(0xFF512DA8),
                      bg: const Color(0xFFEDE7F6),
                      rate: tempBuffalo,
                      onChanged: (v) => setSheetState(() => tempBuffalo = v),
                    ),
                    for (int i = 0; i < tempExtras.length; i++) ...[
                      const Divider(height: 20, color: Color(0x224A2E18)),
                      _rateTile(
                        emoji: '\u{1F95B}',
                        label: tempExtras[i]['name'].toString(),
                        color: _dark,
                        bg: const Color(0xFFFFF3E0),
                        rate: (tempExtras[i]['rate'] as num).toDouble(),
                        onChanged: (v) =>
                            setSheetState(() => tempExtras[i]['rate'] = v),
                        onDelete: () =>
                            setSheetState(() => tempExtras.removeAt(i)),
                      ),
                    ],
                    const Divider(height: 24, color: Color(0x224A2E18)),
                    Text(
                      'Add New Milk Type',
                      style: GoogleFonts.outfit(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: _dark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: newNameCtrl,
                      decoration: InputDecoration(
                        hintText: 'e.g. Toned, A2 Milk',
                        isDense: true,
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0x334A2E18),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _stepperBtn(
                          icon: Icons.remove,
                          onTap: () {
                            if (newRate > 20) setSheetState(() => newRate -= 1);
                          },
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            '\u20B9${newRate.toStringAsFixed(0)} / L',
                            style: GoogleFonts.fraunces(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: _dark,
                            ),
                          ),
                        ),
                        _stepperBtn(
                          icon: Icons.add,
                          onTap: () {
                            if (newRate < 200)
                              setSheetState(() => newRate += 1);
                          },
                        ),
                        const Spacer(),
                        ElevatedButton.icon(
                          onPressed: () {
                            final name = newNameCtrl.text.trim();
                            if (name.isEmpty) return;
                            setSheetState(() {
                              tempExtras.add({'name': name, 'rate': newRate});
                              newNameCtrl.clear();
                            });
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _dark,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: const Icon(Icons.add, size: 17),
                          label: const Text('Add'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _cowRate = tempCow;
                          _buffaloRate = tempBuffalo;
                          _extraMilks
                            ..clear()
                            ..addAll(tempExtras);
                        });
                        Navigator.pop(sheetCtx);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _dark,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        'Save Milk Rates',
                        style: GoogleFonts.outfit(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ).whenComplete(newNameCtrl.dispose);
  }

  Widget _rateTile({
    required String emoji,
    required String label,
    required Color color,
    required Color bg,
    required double rate,
    required ValueChanged<double> onChanged,
    VoidCallback? onDelete,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(emoji, style: const TextStyle(fontSize: 20)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: _dark,
                    ),
                  ),
                  Text(
                    '\u20B9${rate.toStringAsFixed(0)} per litre',
                    style: GoogleFonts.outfit(fontSize: 12, color: _mid),
                  ),
                ],
              ),
            ),
            if (onDelete != null)
              IconButton(
                onPressed: onDelete,
                tooltip: 'Delete milk type',
                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.red,
                  size: 20,
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            _stepperBtn(
              icon: Icons.remove,
              onTap: () {
                if (rate > 20) {
                  onChanged(rate - 1);
                }
              },
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                '\u20B9${rate.toStringAsFixed(0)}',
                style: GoogleFonts.fraunces(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: _dark,
                ),
              ),
            ),
            _stepperBtn(
              icon: Icons.add,
              onTap: () {
                if (rate < 200) {
                  onChanged(rate + 1);
                }
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _stepperBtn({required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: const Color(0xFFECE4D6),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 18, color: _dark),
      ),
    );
  }
}
