import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import '../../../../../core/routing/app_routes.dart';
import '../../../../../core/widgets/manager_scaffold.dart';
import '../../providers/operating_mode_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _promptShown = false;

  // Brand palette
  static const Color _surface     = Color(0xEAFFFBEA);
  static const Color _darkBrown   = Color(0xFF3D2314);
  static const Color _mediumBrown = Color(0xFF5A3E2B);
  static const Color _subText     = Color(0xFF6E5647);
  static const Color _border      = Color(0xFFE8DFC8);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkIncompleteSetup());
  }

  Future<void> _checkIncompleteSetup() async {
    if (!mounted || _promptShown) return;
    await ref.read(businessProfileProvider.notifier).loadForCurrentManager();
    if (!mounted || _promptShown) return;

    final profile = ref.read(businessProfileProvider);
    final missingShopDetails =
        profile.dairyName.trim().isEmpty || profile.address.trim().isEmpty;
    if (!missingShopDetails) return;

    _promptShown = true;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFFFDF7),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Complete Your Shop Setup',
          style: GoogleFonts.fraunces(
            color: _darkBrown,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          'No dairy or shop details are saved for this account yet. Complete the 3-step Milk Booth Setup to save them to your profile.',
          style: GoogleFonts.outfit(
            color: _subText,
            fontSize: 13.5,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Later',
              style: GoogleFonts.outfit(color: _subText),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.push(AppRoutes.setupProfile);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _darkBrown,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'Setup Now',
              style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final businessProfile = ref.watch(businessProfileProvider);
    final isShopIncomplete =
        businessProfile.dairyName.trim().isEmpty ||
        businessProfile.address.trim().isEmpty;

    return ManagerScaffold(
      title: 'Settings',
      subtitle: 'Business & app preferences',
      titleIcon: Icons.settings_rounded,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: [
          // â”€â”€ Business Profile Card â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.white, width: 1.2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x06000000),
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: _darkBrown.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.storefront_outlined,
                    color: _darkBrown,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        businessProfile.dairyName.trim().isNotEmpty
                            ? businessProfile.dairyName
                            : 'Shop Details Pending',
                        style: GoogleFonts.fraunces(
                          color: _darkBrown,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Owner: ${businessProfile.ownerName.isNotEmpty ? businessProfile.ownerName : 'Not set'} \u2022 ${businessProfile.phone.isNotEmpty ? businessProfile.phone : 'Tap to setup'}',
                        style: GoogleFonts.outfit(
                          color: _subText,
                          fontSize: 12.5,
                        ),
                      ),
                      if (isShopIncomplete) ...[
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: () => context.push(AppRoutes.setupProfile),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: _darkBrown,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Setup Shop Details',
                              style: GoogleFonts.outfit(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: businessProfile.isSolo
                              ? const Color(0xFFE2F4EA)
                              : const Color(0xFFE3F2FD),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              businessProfile.isSolo
                                  ? Icons.delivery_dining_outlined
                                  : Icons.groups_outlined,
                              size: 13,
                              color: businessProfile.isSolo
                                  ? const Color(0xFF2E7D32)
                                  : const Color(0xFF1565C0),
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                businessProfile.isSolo
                                    ? 'Solo Milkman (Self Delivery)'
                                    : 'Multi-Staff (Team Mode)',
                                style: GoogleFonts.outfit(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: businessProfile.isSolo
                                      ? const Color(0xFF2E7D32)
                                      : const Color(0xFF1565C0),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    context.push(AppRoutes.setupProfile);
                  },
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: _darkBrown.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: _darkBrown,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),

          // â”€â”€ Business & Payments section â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
          _SectionLabel(
            label: 'Business & Payments',
            darkBrown: _darkBrown,
            subText: _subText,
          ),
          const SizedBox(height: 10),
          _SettingsCard(
            surface: _surface,
            border: _border,
            tiles: [
              _SettingsTileData(
                icon: Icons.hub_outlined,
                label: 'Operating & Distribution Model',
                onTap: () => context.push(AppRoutes.setupProfile),
              ),
              _SettingsTileData(
                icon: Icons.qr_code_2,
                label: 'UPI ID & Payment QR Setup',
                onTap: () => _showUpiConfigSheet(context),
              ),
              _SettingsTileData(
                icon: Icons.water_drop_outlined,
                label: 'Milk Price Setup',
                onTap: () => context.push(AppRoutes.milkTypes),
              ),
              _SettingsTileData(
                icon: Icons.group_outlined,
                label: 'Staff Management',
                onTap: () => context.push(AppRoutes.staff),
              ),
            ],
            darkBrown: _darkBrown,
            mediumBrown: _mediumBrown,
            subText: _subText,
          ),
          const SizedBox(height: 28),

          // â”€â”€ Operations & AI Tools section â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
          _SectionLabel(
            label: 'Operations & AI Tools',
            darkBrown: _darkBrown,
            subText: _subText,
          ),
          const SizedBox(height: 10),
          _SettingsCard(
            surface: _surface,
            border: _border,
            tiles: [
              _SettingsTileData(
                icon: Icons.beach_access_outlined,
                label: 'Vacation Requests',
                onTap: () => context.push(AppRoutes.vacation),
              ),
              _SettingsTileData(
                icon: Icons.electric_bolt_outlined,
                label: 'Emergency Orders',
                onTap: () => context.push(AppRoutes.emergency),
              ),
              _SettingsTileData(
                icon: Icons.trending_up_outlined,
                label: 'Tomorrow Demand Forecast',
                onTap: () => context.push(AppRoutes.demandForecast),
              ),
              _SettingsTileData(
                icon: Icons.smart_toy_outlined,
                label: 'AI Operations Assistant',
                onTap: () => context.push(AppRoutes.aiAssistant),
              ),
              _SettingsTileData(
                icon: Icons.analytics_outlined,
                label: 'Business Analytics',
                onTap: () => context.push(AppRoutes.analytics),
              ),
            ],
            darkBrown: _darkBrown,
            mediumBrown: _mediumBrown,
            subText: _subText,
          ),
          const SizedBox(height: 28),

          // â”€â”€ App & Account section â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
          _SectionLabel(
            label: 'App & Account',
            darkBrown: _darkBrown,
            subText: _subText,
          ),
          const SizedBox(height: 10),
          _SettingsCard(
            surface: _surface,
            border: _border,
            tiles: [
              _SettingsTileData(
                icon: Icons.info_outline,
                label: 'About Vanthenda Paalkaran',
                onTap: () => _showAbout(context),
              ),
              _SettingsTileData(
                icon: Icons.logout,
                label: 'Sign Out',
                isDestructive: true,
                onTap: () => _confirmSignOut(context),
              ),
            ],
            darkBrown: _darkBrown,
            mediumBrown: _mediumBrown,
            subText: _subText,
          ),
          const SizedBox(height: 20),

          // App version note
          Center(
            child: Text(
              'Vanthenda Paalkaran v1.0.0\nZero-Commission Dairy ERP',
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                color: _subText.withOpacity(0.6),
                fontSize: 11.5,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showUpiConfigSheet(BuildContext context) {
    final upiCtrl  = TextEditingController(text: 'paalkaran@oksbi');
    final nameCtrl = TextEditingController(text: 'Vanthenda Paalkaran');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Color(0xFFF7F2E7),
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          left: 24,
          right: 24,
          top: 24,
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: _border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                'UPI Configuration',
                style: GoogleFonts.fraunces(
                  color: _darkBrown,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Customers will scan and transfer milk payments directly to this UPI account with zero commissions.',
                style: GoogleFonts.outfit(
                  color: _subText,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 20),
              _StyledTextField(
                controller: upiCtrl,
                label: 'UPI ID (e.g. 9840123456@paytm)',
                prefixIcon: Icons.qr_code_2,
                darkBrown: _darkBrown,
                border: _border,
                surface: _surface,
              ),
              const SizedBox(height: 14),
              _StyledTextField(
                controller: nameCtrl,
                label: 'Payee Business Name',
                prefixIcon: Icons.storefront_outlined,
                darkBrown: _darkBrown,
                border: _border,
                surface: _surface,
              ),
              const SizedBox(height: 24),
              GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'UPI ID updated to ${upiCtrl.text.trim()}!',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                      ),
                      backgroundColor: const Color(0xFF2E7D52),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  );
                },
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    color: _darkBrown,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x303D2314),
                        blurRadius: 12,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'Save UPI Settings',
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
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

  void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'Vanthenda Paalkaran',
      applicationVersion: '1.0.0',
      applicationLegalese:
          '\u00A9 2026 Vanthenda Paalkaran \u2022 Zero-Commission Dairy ERP',
    );
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: const Color(0xFFF7F2E7),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFFEBEE),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.logout,
                        color: Color(0xFFD32F2F), size: 22),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Sign Out?',
                    style: GoogleFonts.fraunces(
                      color: _darkBrown,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Are you sure you want to sign out of Vanthenda Paalkaran?',
                style: GoogleFonts.outfit(
                  color: _subText,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _mediumBrown,
                        side: BorderSide(color: _border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: Text(
                        'Cancel',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFD32F2F),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: Text(
                        'Sign Out',
                        style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (confirm == true && context.mounted) {
      context.go(AppRoutes.login);
    }
  }
}

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
//  Section Label
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class _SectionLabel extends StatelessWidget {
  final String label;
  final Color darkBrown;
  final Color subText;

  const _SectionLabel({
    required this.label,
    required this.darkBrown,
    required this.subText,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        label.toUpperCase(),
        style: GoogleFonts.outfit(
          color: subText,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.0,
        ),
      ),
    );
  }
}

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
//  Settings Card (grouped tiles)
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class _SettingsTileData {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDestructive;

  const _SettingsTileData({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isDestructive = false,
  });
}

class _SettingsCard extends StatelessWidget {
  final List<_SettingsTileData> tiles;
  final Color surface;
  final Color border;
  final Color darkBrown;
  final Color mediumBrown;
  final Color subText;

  const _SettingsCard({
    required this.tiles,
    required this.surface,
    required this.border,
    required this.darkBrown,
    required this.mediumBrown,
    required this.subText,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: List.generate(tiles.length, (i) {
          final tile = tiles[i];
          final isLast = i == tiles.length - 1;
          final iconColor = tile.isDestructive
              ? const Color(0xFFD32F2F)
              : darkBrown;
          final textColor = tile.isDestructive
              ? const Color(0xFFD32F2F)
              : darkBrown;
          final iconBg = tile.isDestructive
              ? const Color(0xFFFFEBEE)
              : darkBrown.withOpacity(0.07);

          return Column(
            children: [
              InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  tile.onTap();
                },
                borderRadius: BorderRadius.vertical(
                  top: i == 0 ? const Radius.circular(20) : Radius.zero,
                  bottom: isLast ? const Radius.circular(20) : Radius.zero,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: iconBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(tile.icon, color: iconColor, size: 18),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          tile.label,
                          style: GoogleFonts.outfit(
                            color: textColor,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: subText.withOpacity(0.6),
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
              if (!isLast)
                Divider(
                  height: 1,
                  indent: 66,
                  endIndent: 16,
                  color: border.withOpacity(0.7),
                ),
            ],
          );
        }),
      ),
    );
  }
}

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
//  Styled TextField
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class _StyledTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData prefixIcon;
  final Color darkBrown;
  final Color border;
  final Color surface;

  const _StyledTextField({
    required this.controller,
    required this.label,
    required this.prefixIcon,
    required this.darkBrown,
    required this.border,
    required this.surface,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      style: GoogleFonts.outfit(color: darkBrown, fontWeight: FontWeight.w500),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.outfit(
          color: darkBrown.withOpacity(0.6),
          fontSize: 13,
        ),
        prefixIcon: Icon(prefixIcon, color: darkBrown.withOpacity(0.7), size: 20),
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: darkBrown, width: 1.5),
        ),
      ),
    );
  }
}
