import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../../core/database/supabase_service.dart';
import '../../../../../core/routing/app_routes.dart';
import '../../../../../core/widgets/customer_scaffold.dart';
import '../../providers/customer_profile_provider.dart';
import '../../providers/customer_vendor_provider.dart';

class CustomerSettingsScreen extends ConsumerStatefulWidget {
  const CustomerSettingsScreen({super.key});

  @override
  ConsumerState<CustomerSettingsScreen> createState() =>
      _CustomerSettingsScreenState();
}

class _CustomerSettingsScreenState
    extends ConsumerState<CustomerSettingsScreen> {
  static const Color _bg = Color(0xFFFAF6EE);
  static const Color _surface = Color(0xEAFFFBEA);
  static const Color _darkBrown = Color(0xFF3D2314);
  static const Color _mediumBrown = Color(0xFF5A3E2B);
  static const Color _subText = Color(0xFF6E5647);
  static const Color _border = Color(0xFFE8DFC8);
  static const Color _goldAccent = Color(0xFFFFF3AB);
  static const Color _logoutCrimson = Color(0xFFD32F2F);

  bool _deliveryUpdates = true;
  bool _promotionalOffers = false;
  bool _paymentReminders = true;
  String _selectedLanguage = 'English';
  String _selectedTheme = 'Warm Dairy Cream';

  Future<void> _confirmSignOut(BuildContext context) async {
    HapticFeedback.mediumImpact();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Log Out?',
          style: GoogleFonts.fraunces(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: _darkBrown,
          ),
        ),
        content: Text(
          'You will be signed out of Vanthenda Paalkaran and returned to the login screen.',
          style: GoogleFonts.outfit(fontSize: 13, color: _mediumBrown),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.outfit(
                color: _subText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _logoutCrimson,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Log Out',
              style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await SupabaseService.auth.signOut();
      if (context.mounted) context.go(AppRoutes.login);
    }
  }

  void _showChangePasswordSheet() {
    HapticFeedback.selectionClick();
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();

    _showThemedSheet(
      title: 'Change Password',
      subtitle: 'Update your customer portal password',
      icon: Icons.lock_outline_rounded,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildSheetTextField(currentCtrl, 'Current Password', obscure: true),
          const SizedBox(height: 10),
          _buildSheetTextField(newCtrl, 'New Password', obscure: true),
          const SizedBox(height: 10),
          _buildSheetTextField(
            confirmCtrl,
            'Confirm New Password',
            obscure: true,
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _darkBrown,
                foregroundColor: _surface,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              onPressed: () {
                HapticFeedback.lightImpact();
                Navigator.pop(context);
              },
              child: Text(
                'Update Password',
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showLinkedAccountsSheet() {
    HapticFeedback.selectionClick();
    final profile = ref.read(customerProfileProvider);
    _showThemedSheet(
      title: 'Linked Accounts',
      subtitle: 'Connected login & UPI accounts',
      icon: Icons.link_rounded,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildLinkedAccountRow(
            icon: Icons.phone_android_rounded,
            label: 'Mobile Number',
            value: profile.phone,
            status: 'Primary',
          ),
          const SizedBox(height: 10),
          _buildLinkedAccountRow(
            icon: Icons.mail_outline_rounded,
            label: 'Email Account',
            value: profile.email,
            status: 'Connected',
          ),
          const SizedBox(height: 10),
          _buildLinkedAccountRow(
            icon: Icons.account_balance_wallet_outlined,
            label: 'UPI ID',
            value: 'priya@okicici',
            status: 'Verified',
          ),
        ],
      ),
    );
  }

  void _showPickerSheet({
    required String title,
    required String subtitle,
    required IconData icon,
    required List<String> options,
    required String selected,
    required ValueChanged<String> onSelected,
  }) {
    HapticFeedback.selectionClick();
    _showThemedSheet(
      title: title,
      subtitle: subtitle,
      icon: icon,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: options.map((option) {
          final isCurrent = option == selected;
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                onSelected(option);
                Navigator.pop(context);
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: isCurrent ? _darkBrown : _bg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isCurrent ? _darkBrown : _border,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        option,
                        style: GoogleFonts.outfit(
                          fontSize: 13.5,
                          fontWeight:
                              isCurrent ? FontWeight.w700 : FontWeight.w500,
                          color: isCurrent ? _surface : _darkBrown,
                        ),
                      ),
                    ),
                    if (isCurrent)
                      const Icon(
                        Icons.check_rounded,
                        color: _surface,
                        size: 18,
                      ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  void _showLegalInfoSheet(String title, String body) {
    HapticFeedback.selectionClick();
    _showThemedSheet(
      title: title,
      subtitle: 'Vanthenda Paalkaran â€¢ Customer Policy',
      icon: Icons.description_outlined,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _bg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _border),
            ),
            child: Text(
              body,
              style: GoogleFonts.outfit(
                fontSize: 12.5,
                color: _mediumBrown,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _darkBrown,
                foregroundColor: _surface,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Close',
                style: GoogleFonts.outfit(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showThemedSheet({
    required String title,
    required String subtitle,
    required IconData icon,
    required Widget child,
  }) {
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: _darkBrown.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: _goldAccent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(icon, color: _darkBrown, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: GoogleFonts.fraunces(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: _darkBrown,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            subtitle,
                            style: GoogleFonts.outfit(
                              fontSize: 11.5,
                              color: _subText,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSheetTextField(
    TextEditingController controller,
    String hint, {
    bool obscure = false,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      style: GoogleFonts.outfit(fontSize: 13.5, color: _darkBrown),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.outfit(fontSize: 13, color: _subText),
        filled: true,
        fillColor: _bg,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _darkBrown, width: 1.3),
        ),
      ),
    );
  }

  Widget _buildLinkedAccountRow({
    required IconData icon,
    required String label,
    required String value,
    required String status,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          Icon(icon, color: _darkBrown, size: 20),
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
                Text(
                  value,
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _darkBrown,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _border),
            ),
            child: Text(
              status,
              style: GoogleFonts.outfit(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: _darkBrown,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentVendorName =
        ref.watch(customerSubscriptionProvider).vendor.dairyName;

    return CustomerScaffold(
      title: 'Settings',
      subtitle: 'Account, notifications & legal info',
      titleIcon: Icons.settings_outlined,
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // â”€â”€ 1. Account Settings Card â”€â”€
            _buildSectionTitle('Account Settings'),
            const SizedBox(height: 8),
            _buildSectionCard(
              children: [
                _buildNavRow(
                  icon: Icons.storefront_rounded,
                  title: 'Dairy Vendor & Plan',
                  trailingText: currentVendorName,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    context.push(
                      AppRoutes.customerSelectVendor,
                      extra: {'isSwitching': true},
                    );
                  },
                ),
                _buildCardDivider(),
                _buildNavRow(
                  icon: Icons.lock_outline_rounded,
                  title: 'Change Password',
                  onTap: _showChangePasswordSheet,
                ),
                _buildCardDivider(),
                _buildNavRow(
                  icon: Icons.link_rounded,
                  title: 'Linked Accounts',
                  onTap: _showLinkedAccountsSheet,
                ),
              ],
            ),
            const SizedBox(height: 18),

            // â”€â”€ 2. Notifications Card â”€â”€
            _buildSectionTitle('Notifications'),
            const SizedBox(height: 8),
            _buildSectionCard(
              children: [
                _buildToggleRow(
                  icon: Icons.local_shipping_outlined,
                  title: 'Delivery Updates',
                  value: _deliveryUpdates,
                  onChanged: (v) => setState(() => _deliveryUpdates = v),
                ),
                _buildCardDivider(),
                _buildToggleRow(
                  icon: Icons.local_offer_outlined,
                  title: 'Promotional Offers',
                  value: _promotionalOffers,
                  onChanged: (v) => setState(() => _promotionalOffers = v),
                ),
                _buildCardDivider(),
                _buildToggleRow(
                  icon: Icons.receipt_long_outlined,
                  title: 'Payment Reminders',
                  value: _paymentReminders,
                  onChanged: (v) => setState(() => _paymentReminders = v),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // â”€â”€ 3. App Settings Card â”€â”€
            _buildSectionTitle('App Settings'),
            const SizedBox(height: 8),
            _buildSectionCard(
              children: [
                _buildNavRow(
                  icon: Icons.language_rounded,
                  title: 'Language',
                  trailingText: _selectedLanguage,
                  onTap: () => _showPickerSheet(
                    title: 'App Language',
                    subtitle: 'Choose your preferred language',
                    icon: Icons.language_rounded,
                    options: const ['English', 'à®¤à®®à®¿à®´à¯ (Tamil)'],
                    selected: _selectedLanguage,
                    onSelected: (val) =>
                        setState(() => _selectedLanguage = val),
                  ),
                ),
                _buildCardDivider(),
                _buildNavRow(
                  icon: Icons.palette_outlined,
                  title: 'Theme',
                  trailingText: _selectedTheme,
                  onTap: () => _showPickerSheet(
                    title: 'App Theme',
                    subtitle: 'Select visual appearance',
                    icon: Icons.palette_outlined,
                    options: const ['Warm Dairy Cream', 'Classic Light'],
                    selected: _selectedTheme,
                    onSelected: (val) => setState(() => _selectedTheme = val),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // â”€â”€ 4. Legal & Information Card â”€â”€
            _buildSectionTitle('Legal & Information'),
            const SizedBox(height: 8),
            _buildSectionCard(
              children: [
                _buildNavRow(
                  icon: Icons.gavel_rounded,
                  title: 'Terms & Conditions',
                  onTap: () => _showLegalInfoSheet(
                    'Terms & Conditions',
                    'Daily doorstep milk delivery is scheduled between 05:30 AM and 07:00 AM. Extra milk requests and vacation pauses submitted before 09:00 PM apply from the next morning drop.',
                  ),
                ),
                _buildCardDivider(),
                _buildNavRow(
                  icon: Icons.privacy_tip_outlined,
                  title: 'Privacy Policy',
                  onTap: () => _showLegalInfoSheet(
                    'Privacy Policy',
                    'Your phone number, delivery address, and billing records are used solely to fulfill your daily milk deliveries and send doorstep notifications.',
                  ),
                ),
                _buildCardDivider(),
                _buildNavRow(
                  icon: Icons.currency_rupee_rounded,
                  title: 'Refund Policy',
                  onTap: () => _showLegalInfoSheet(
                    'Refund Policy',
                    'Any missed or paused deliveries are automatically deducted from your monthly milk card statement before invoice generation.',
                  ),
                ),
                _buildCardDivider(),
                _buildNavRow(
                  icon: Icons.info_outline_rounded,
                  title: 'About Us',
                  onTap: () => _showLegalInfoSheet(
                    'About Us',
                    'Vanthenda Paalkaran connects households directly with trusted local dairy vendors and Paalkarans for pure, farm-fresh morning milk delivery.',
                  ),
                ),
                _buildCardDivider(),
                _buildNavRow(
                  icon: Icons.article_outlined,
                  title: 'Licenses',
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: 'Vanthenda Paalkaran',
                    applicationVersion: 'v1.2.4',
                  ),
                ),
                _buildCardDivider(),
                _buildInfoRow(
                  icon: Icons.verified_outlined,
                  title: 'App Version',
                  value: 'v1.2.4',
                ),
              ],
            ),

            // Extra separation to prevent accidental taps
            const SizedBox(height: 28),

            // â”€â”€ 5. Log Out Button (Warm Cream #FFFDF5 + Crimson #D32F2F) â”€â”€
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  backgroundColor: _surface,
                  foregroundColor: _logoutCrimson,
                  side: const BorderSide(color: _logoutCrimson, width: 1.3),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () => _confirmSignOut(context),
                child: Text(
                  'Log Out',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.outfit(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: _logoutCrimson,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: GoogleFonts.fraunces(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: _darkBrown,
        ),
      ),
    );
  }

  Widget _buildSectionCard({required List<Widget> children}) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(18),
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
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }

  Widget _buildCardDivider() {
    return const Divider(
      height: 1,
      thickness: 1,
      indent: 46,
      endIndent: 14,
      color: _border,
    );
  }

  Widget _buildNavRow({
    required IconData icon,
    required String title,
    String? trailingText,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Icon(icon, size: 20, color: _darkBrown),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: GoogleFonts.outfit(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: _darkBrown,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (trailingText != null) ...[
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  trailingText,
                  style: GoogleFonts.outfit(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: _subText,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
            const SizedBox(width: 6),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: _subText,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToggleRow({
    required IconData icon,
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: _darkBrown),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: GoogleFonts.outfit(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: _darkBrown,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Switch.adaptive(
            value: value,
            activeTrackColor: _darkBrown,
            activeThumbColor: _surface,
            onChanged: (v) {
              HapticFeedback.selectionClick();
              onChanged(v);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          Icon(icon, size: 20, color: _darkBrown),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: GoogleFonts.outfit(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: _darkBrown,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: GoogleFonts.outfit(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: _subText,
            ),
          ),
        ],
      ),
    );
  }
}

