import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/database/mock_data.dart';
import '../../../../core/database/supabase_service.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/dairy_design_tokens.dart';
import '../../../../core/widgets/gradient_background.dart';

class StaffProfileScreen extends StatelessWidget {
  const StaffProfileScreen({super.key});

  Future<void> _callManager(String phone) async {
    final clean = phone.replaceAll(RegExp(r'\D'), '');
    if (clean.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: clean);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vendor = MockDataStore.vendors.first;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GradientBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: DairySpacing.screenMargin,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: DairyColors.goldAccent.withValues(alpha: 0.45),
                  border: const Border(
                    bottom: BorderSide(color: DairyColors.border, width: 1),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Staff Profile',
                      style: DairyTypography.heading(fontSize: 19),
                    ),
                    Text(
                      'Assigned dairy, route & account settings',
                      style: DairyTypography.body(
                        color: DairyColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(DairySpacing.screenMargin),
                  children: [
                    // Staff Identity Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: DairyColors.surface,
                        borderRadius:
                            BorderRadius.circular(DairySpacing.cardRadius),
                        border: Border.all(color: DairyColors.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: const BoxDecoration(
                              color: DairyColors.primary,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'MK',
                              style: DairyTypography.heading(
                                color: DairyColors.surfaceSolid,
                                fontSize: 18,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Muthu K',
                                  style: DairyTypography.heading(fontSize: 17),
                                ),
                                Text(
                                  '+91 98405 11223',
                                  style: DairyTypography.money(
                                    color: DairyColors.textMuted,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: DairyColors.paidBg,
                                    borderRadius: BorderRadius.circular(
                                      DairySpacing.pillRadius,
                                    ),
                                  ),
                                  child: Text(
                                    'Delivery Boy · Active',
                                    style: DairyTypography.body(
                                      color: DairyColors.paidFg,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: DairySpacing.md),

                    // Assigned Dairy & Manager
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: DairyColors.surface,
                        borderRadius:
                            BorderRadius.circular(DairySpacing.cardRadius),
                        border: Border.all(color: DairyColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Assigned Dairy',
                            style: DairyTypography.body(
                              color: DairyColors.textMuted,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      vendor.businessName,
                                      style: DairyTypography.heading(
                                        fontSize: 15.5,
                                      ),
                                    ),
                                    Text(
                                      'Manager: ${vendor.ownerName} · ${vendor.phone}',
                                      style: DairyTypography.body(
                                        color: DairyColors.textMuted,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Call Manager',
                                constraints: const BoxConstraints(
                                  minWidth: DairySpacing.minTouchTarget,
                                  minHeight: DairySpacing.minTouchTarget,
                                ),
                                style: IconButton.styleFrom(
                                  backgroundColor: DairyColors.paidBg,
                                ),
                                icon: const Icon(
                                  Icons.call_outlined,
                                  color: DairyColors.paidFg,
                                  size: 20,
                                ),
                                onPressed: () => _callManager(vendor.phone),
                              ),
                            ],
                          ),
                          const Divider(
                            height: 20,
                            color: DairyColors.borderSubtle,
                          ),
                          _ProfileInfoRow(
                            icon: Icons.alt_route_rounded,
                            label: 'Assigned Areas',
                            value: vendor.assignedAreas.join(', '),
                          ),
                          const SizedBox(height: 10),
                          const _ProfileInfoRow(
                            icon: Icons.schedule_rounded,
                            label: 'Shift Timings',
                            value: 'Morning 05:30 AM · Evening 04:30 PM',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: DairySpacing.md),

                    // Preferences & Actions
                    Container(
                      decoration: BoxDecoration(
                        color: DairyColors.surface,
                        borderRadius:
                            BorderRadius.circular(DairySpacing.cardRadius),
                        border: Border.all(color: DairyColors.border),
                      ),
                      child: Column(
                        children: [
                          ListTile(
                            leading: const Icon(
                              Icons.notifications_outlined,
                              color: DairyColors.primary,
                            ),
                            title: Text(
                              'Rider Alerts & Notices',
                              style: DairyTypography.body(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            trailing: const Icon(
                              Icons.chevron_right_rounded,
                              color: DairyColors.textMuted,
                            ),
                            onTap: () =>
                                context.push(AppRoutes.staffNotifications),
                          ),
                          const Divider(
                            height: 1,
                            color: DairyColors.borderSubtle,
                          ),
                          ListTile(
                            leading: const Icon(
                              Icons.language_rounded,
                              color: DairyColors.primary,
                            ),
                            title: Text(
                              'App Language',
                              style: DairyTypography.body(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            trailing: const Icon(
                              Icons.chevron_right_rounded,
                              color: DairyColors.textMuted,
                            ),
                            onTap: () => context.go(AppRoutes.language),
                          ),
                          const Divider(
                            height: 1,
                            color: DairyColors.borderSubtle,
                          ),
                          ListTile(
                            leading: const Icon(
                              Icons.logout_rounded,
                              color: DairyColors.errorFg,
                            ),
                            title: Text(
                              'Sign Out',
                              style: DairyTypography.body(
                                color: DairyColors.errorFg,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onTap: () => _confirmSignOut(context),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: DairyColors.sheetBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DairySpacing.cardRadius),
        ),
        title: Text('Sign Out', style: DairyTypography.heading(fontSize: 18)),
        content: Text(
          'Are you sure you want to sign out of the Staff Portal?',
          style: DairyTypography.body(color: DairyColors.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: DairyTypography.body(color: DairyColors.textMuted),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: DairyColors.errorFg,
              foregroundColor: Colors.white,
            ),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      HapticFeedback.lightImpact();
      await SupabaseService.auth.signOut();
      if (context.mounted) context.go(AppRoutes.login);
    }
  }
}

class _ProfileInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ProfileInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: DairyColors.primaryMedium),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: DairyTypography.body(
                  color: DairyColors.textMuted,
                  fontSize: 11.5,
                ),
              ),
              Text(
                value,
                style: DairyTypography.body(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
