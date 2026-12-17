import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../../../core/routing/app_routes.dart';
import '../../../../../core/theme/dairy_design_tokens.dart';
import '../../../../../core/widgets/gradient_background.dart';
import '../../../../vendor_portal/data/repositories/delivery_repository.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/operating_mode_provider.dart';
import '../../widgets/dashboard_widgets.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  static const Color _darkBrown = DairyColors.primary;

  @override
  Widget build(BuildContext context) {
    final statsAsync = ref.watch(dashboardStatsProvider);
    final deliveriesAsync = ref.watch(todaysDeliveriesProvider);
    final customerNamesAsync = ref.watch(dashboardCustomerNamesProvider);
    final milkTypeNames = ref.watch(dashboardMilkTypeNamesProvider);
    final businessProfile = ref.watch(businessProfileProvider);

    final brandTitle = businessProfile.dairyName.trim().isNotEmpty
        ? businessProfile.dairyName.trim()
        : 'Vanthenda Paalkaran';

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
    );

    return GradientBackground(
      textureOpacity: 1.0,
      child: RefreshIndicator(
        color: DairyColors.primary,
        backgroundColor: DairyColors.surfaceSolid,
        onRefresh: () async {
          ref.invalidate(dashboardStatsProvider);
          ref.invalidate(activeCustomerCountProvider);
          ref.invalidate(todaysDeliveriesProvider);
          ref.invalidate(dashboardCustomerNamesProvider);
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isTablet =
                constraints.maxWidth >= DairySpacing.tabletBreakpoint;
            final textScale = MediaQuery.textScalerOf(context).scale(1.0);
            final stackMetrics = constraints.maxWidth < 290 || textScale > 1.35;

            return CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: DashboardHeroHeader(
                    brandName: brandTitle,
                    subtitle: 'VENDOR DASHBOARD',
                    hasUnreadNotifications: true,
                    onNotificationsTap: () =>
                        context.push(AppRoutes.managerNotifications),
                    onMenuTap: () => _openSideMenu(context),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    DairySpacing.screenMargin,
                    DairySpacing.xs,
                    DairySpacing.screenMargin,
                    DairySpacing.xl,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      // Dispatch Target & Key Metrics
                      statsAsync.when(
                        loading: () => _buildOverviewSection(
                          deliveredLiters: 0,
                          targetLiters: 120,
                          revenueToday: 0,
                          pendingRoutes: 0,
                          isTablet: isTablet,
                          stackMetrics: stackMetrics,
                        ),
                        error: (_, __) => _buildOverviewSection(
                          deliveredLiters: 0,
                          targetLiters: 120,
                          revenueToday: 0,
                          pendingRoutes: 0,
                          isTablet: isTablet,
                          stackMetrics: stackMetrics,
                        ),
                        data: (stats) {
                          final delivered =
                              (stats['morningLiters'] as num?)?.toDouble() ??
                              0.0;
                          final target =
                              (stats['morningTarget'] as num?)?.toDouble() ??
                              120.0;
                          final revenue =
                              (stats['revenueToday'] as num?)?.toDouble() ??
                              0.0;
                          final pending =
                              (stats['pendingDeliveries'] as num?)?.toInt() ??
                              0;
                          return _buildOverviewSection(
                            deliveredLiters: delivered,
                            targetLiters: target,
                            revenueToday: revenue,
                            pendingRoutes: pending,
                            isTablet: isTablet,
                            stackMetrics: stackMetrics,
                          );
                        },
                      ),
                      const SizedBox(height: DairySpacing.lg),

                      // Recent Deliveries (restored card-in-container style)
                      _buildRecentDeliveriesCard(
                        context,
                        deliveriesAsync: deliveriesAsync,
                        customerNames:
                            customerNamesAsync.asData?.value ?? const {},
                        milkTypeNames: milkTypeNames,
                      ),
                    ]),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildOverviewSection({
    required double deliveredLiters,
    required double targetLiters,
    required double revenueToday,
    required int pendingRoutes,
    required bool isTablet,
    required bool stackMetrics,
  }) {
    final currency = NumberFormat.decimalPattern('en_IN');

    final dispatchCard = DispatchProgressCard(
      deliveredLiters: deliveredLiters,
      targetLiters: targetLiters,
      onViewRoute: () => context.go(AppRoutes.delivery),
    );

    final revenueCard = DashboardMetricCard(
      icon: Icons.account_balance_wallet_outlined,
      label: "Today's revenue",
      value: '\u20B9${currency.format(revenueToday)}',
      caption: 'Revenue overview',
      onTap: () => context.push(AppRoutes.billing),
    );

    final routesCard = DashboardMetricCard(
      icon: Icons.route_outlined,
      label: 'Pending routes',
      value: '$pendingRoutes',
      caption: 'Routes remaining',
      onTap: () => context.go(AppRoutes.delivery),
    );

    final Widget metricsBlock = stackMetrics
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              revenueCard,
              const SizedBox(height: DairySpacing.md),
              routesCard,
            ],
          )
        : IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: revenueCard),
                const SizedBox(width: DairySpacing.md),
                Expanded(child: routesCard),
              ],
            ),
          );

    if (isTablet) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 3, child: dispatchCard),
          const SizedBox(width: DairySpacing.md),
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                revenueCard,
                const SizedBox(height: DairySpacing.md),
                routesCard,
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        dispatchCard,
        const SizedBox(height: DairySpacing.md),
        metricsBlock,
      ],
    );
  }

  String _initialsFor(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Widget _buildRecentDeliveriesCard(
    BuildContext context, {
    required AsyncValue<List<DeliveryModel>> deliveriesAsync,
    required Map<String, String> customerNames,
    required Map<String, String> milkTypeNames,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Recent deliveries',
                style: DairyTypography.heading(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            InkWell(
              onTap: () => context.go(AppRoutes.customers),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'View all',
                      style: DairyTypography.body(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: DairyColors.naturalGreen,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 15,
                      color: DairyColors.naturalGreen,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: DairyColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: DairyColors.border, width: 1),
            boxShadow: const [
              BoxShadow(
                color: DairyColors.cardShadow,
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: deliveriesAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(20),
              child: Center(
                child: CircularProgressIndicator(color: _darkBrown),
              ),
            ),
            error: (_, __) => Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Could not load recent deliveries.',
                style: DairyTypography.body(
                  color: DairyColors.textMuted,
                  fontSize: 13,
                ),
              ),
            ),
            data: (deliveries) {
              if (deliveries.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 20,
                  ),
                  child: Center(
                    child: Text(
                      'No deliveries scheduled for today',
                      textAlign: TextAlign.center,
                      style: DairyTypography.body(
                        color: DairyColors.textMuted,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                );
              }

              final sorted = List<DeliveryModel>.from(deliveries)
                ..sort((a, b) {
                  if (a.isDelivered != b.isDelivered) {
                    return a.isDelivered ? -1 : 1;
                  }
                  final aTime = a.deliveredAt;
                  final bTime = b.deliveredAt;
                  if (aTime != null && bTime != null) {
                    return bTime.compareTo(aTime);
                  }
                  return a.routeSequence.compareTo(b.routeSequence);
                });

              final visible = sorted.take(3).toList();
              final timeFmt = DateFormat('hh:mm a');

              return Column(
                children: List.generate(visible.length, (index) {
                  final d = visible[index];
                  final name =
                      customerNames[d.customerId] ??
                      'Customer ${d.routeSequence}';
                  final milkName = milkTypeNames[d.milkTypeId] ?? 'Milk';
                  final qty = d.isOnVacation
                      ? '0 L'
                      : '${d.effectiveQuantity.toStringAsFixed(1)} L';
                  final timeText = d.deliveredAt != null
                      ? timeFmt.format(d.deliveredAt!)
                      : (d.isOnVacation
                            ? 'Paused'
                            : (d.session == 'evening' ? 'Evening' : 'Morning'));

                  return Column(
                    children: [
                      _buildDeliveryItem(
                        name: name,
                        subtitle: '$milkName \u00B7 $timeText',
                        qty: qty,
                        isDelivered: d.isDelivered,
                      ),
                      if (index < visible.length - 1)
                        const Divider(
                          height: 1,
                          indent: 16,
                          endIndent: 16,
                          color: DairyColors.borderSubtle,
                        ),
                    ],
                  );
                }),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDeliveryItem({
    required String name,
    required String subtitle,
    required String qty,
    required bool isDelivered,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: DairyColors.goldAccent.withValues(alpha: 0.55),
              shape: BoxShape.circle,
            ),
            child: Text(
              _initialsFor(name),
              style: DairyTypography.body(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: DairyColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  softWrap: true,
                  style: DairyTypography.body(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: DairyColors.primary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  softWrap: true,
                  style: DairyTypography.body(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: DairyColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                qty,
                style: DairyTypography.money(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: DairyColors.primary,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isDelivered
                      ? DairyColors.paidBg
                      : DairyColors.pendingBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isDelivered
                          ? Icons.check_rounded
                          : Icons.schedule_rounded,
                      size: 12,
                      color: isDelivered
                          ? DairyColors.paidFg
                          : DairyColors.pendingFg,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      isDelivered ? 'Delivered' : 'Pending',
                      style: DairyTypography.body(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isDelivered
                            ? DairyColors.paidFg
                            : DairyColors.pendingFg,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // â”€â”€ Slide-in Side Menu (from Left to Right) â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  void _openSideMenu(BuildContext context) {
    HapticFeedback.selectionClick();
    final businessProfile = ref.read(businessProfileProvider);
    final isSolo = businessProfile.isSolo;
    final dairyName = businessProfile.dairyName.trim().isNotEmpty
        ? businessProfile.dairyName
        : 'Vanthenda Paalkaran';

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Menu',
      barrierColor: Colors.black.withValues(alpha: 0.35),
      transitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return Align(
          alignment: Alignment.centerLeft,
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: MediaQuery.of(context).size.width * 0.82,
              height: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFFFFFDF5),
                borderRadius: const BorderRadius.horizontal(
                  right: Radius.circular(24),
                ),
                border: Border.all(color: DairyColors.border, width: 1.2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x284A2E18),
                    blurRadius: 24,
                    offset: Offset(6, 0),
                  ),
                ],
              ),
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top Header: Dairy Profile & Close Button
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
                      child: Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: DairyColors.border),
                            ),
                            clipBehavior: Clip.antiAlias,
                            padding: const EdgeInsets.all(4),
                            child: Image.asset(
                              'assets/images/logo.png',
                              fit: BoxFit.contain,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  dairyName,
                                  style: GoogleFonts.outfit(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: _darkBrown,
                                    letterSpacing: -0.2,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(
                                      0xFF10B981,
                                    ).withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    isSolo
                                        ? 'Solo Vendor & Manager'
                                        : 'Vendor & Manager',
                                    style: GoogleFonts.outfit(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF059669),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.of(dialogContext).pop(),
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 24,
                              color: _darkBrown,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1, color: DairyColors.border),

                    // Scrollable Menu Body
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildMenuSectionHeader('MANAGE OPERATIONS'),
                            _buildSideMenuItem(
                              context: dialogContext,
                              icon: Icons.groups_rounded,
                              title: 'Customers',
                              subtitle: 'Add, view & edit customers',
                              route: AppRoutes.customers,
                            ),
                            const SizedBox(height: 4),
                            _buildSideMenuItem(
                              context: dialogContext,
                              icon: Icons.local_shipping_rounded,
                              title: 'Daily Deliveries',
                              subtitle: "Today's deliveries & route map",
                              route: AppRoutes.delivery,
                            ),
                            const SizedBox(height: 16),

                            _buildMenuSectionHeader('BILLING & PAYMENTS'),
                            _buildSideMenuItem(
                              context: dialogContext,
                              icon: Icons.receipt_long_rounded,
                              title: 'Billing',
                              subtitle: 'Generate & publish monthly bills',
                              route: AppRoutes.billing,
                            ),
                            const SizedBox(height: 4),
                            _buildSideMenuItem(
                              context: dialogContext,
                              icon: Icons.payments_rounded,
                              title: 'Payments',
                              subtitle: 'View collection & payment history',
                              route: AppRoutes.payments,
                            ),
                            const SizedBox(height: 16),

                            _buildMenuSectionHeader('REQUESTS'),
                            _buildSideMenuItem(
                              context: dialogContext,
                              icon: Icons.beach_access_rounded,
                              title: 'Vacation Requests',
                              subtitle: 'Pause dates & scheduled leaves',
                              route: AppRoutes.vacation,
                            ),
                            const SizedBox(height: 4),
                            _buildSideMenuItem(
                              context: dialogContext,
                              icon: Icons.bolt_rounded,
                              title: 'Extra Milk Requests',
                              subtitle: 'Urgent extra milk requests',
                              route: AppRoutes.emergency,
                            ),
                            const SizedBox(height: 16),

                            _buildMenuSectionHeader('REPORTS & STAFF'),
                            _buildSideMenuItem(
                              context: dialogContext,
                              icon: Icons.analytics_rounded,
                              title: 'Reports & Analytics',
                              subtitle: 'Volume trends, revenue & growth',
                              route: AppRoutes.analytics,
                            ),
                            const SizedBox(height: 4),
                            _buildSideMenuItem(
                              context: dialogContext,
                              icon: isSolo
                                  ? Icons.delivery_dining_rounded
                                  : Icons.badge_rounded,
                              title: isSolo
                                  ? 'Solo Delivery Mode'
                                  : 'Staff Management',
                              subtitle: isSolo
                                  ? 'Single Vendor â€¢ Direct route run'
                                  : 'Delivery boys & route assignments',
                              badgeText: isSolo ? 'Solo Run' : null,
                              route: isSolo
                                  ? AppRoutes.delivery
                                  : AppRoutes.staff,
                            ),
                            const SizedBox(height: 12),
                          ],
                        ),
                      ),
                    ),

                    // Bottom Footer
                    const Divider(height: 1, color: DairyColors.border),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      child: Column(
                        children: [
                          _buildSideMenuItem(
                            context: dialogContext,
                            icon: Icons.settings_rounded,
                            title: 'Settings',
                            subtitle: 'Shop profile, milk types & rates',
                            route: AppRoutes.settings,
                          ),
                          const SizedBox(height: 4),
                          _SideMenuItemTile(
                            icon: Icons.logout_rounded,
                            title: 'Sign Out',
                            subtitle: 'Switch or exit account',
                            darkBrown: const Color(0xFFDC2626),
                            onTap: () {
                              Navigator.of(dialogContext).pop();
                              _confirmSignOut(context);
                            },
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
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curvedAnimation = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(-1.0, 0.0),
            end: Offset.zero,
          ).animate(curvedAnimation),
          child: child,
        );
      },
    );
  }

  Widget _buildMenuSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 10, bottom: 6, top: 4),
      child: Text(
        title,
        style: GoogleFonts.outfit(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: _darkBrown.withValues(alpha: 0.55),
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildSideMenuItem({
    required BuildContext context,
    required IconData icon,
    required String title,
    String? subtitle,
    String? badgeText,
    required String route,
  }) {
    return _SideMenuItemTile(
      icon: icon,
      title: title,
      subtitle: subtitle,
      badgeText: badgeText,
      darkBrown: _darkBrown,
      onTap: () {
        HapticFeedback.lightImpact();
        Navigator.of(context).pop();
        Future.delayed(const Duration(milliseconds: 140), () {
          if (mounted) this.context.push(route);
        });
      },
    );
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFFFDF5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Sign Out',
          style: GoogleFonts.outfit(
            fontWeight: FontWeight.w700,
            color: _darkBrown,
          ),
        ),
        content: Text(
          'Are you sure you want to sign out from Manager Portal?',
          style: GoogleFonts.outfit(color: _darkBrown.withValues(alpha: 0.8)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.outfit(
                color: _darkBrown.withValues(alpha: 0.6),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Sign Out',
              style: GoogleFonts.outfit(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    if (confirm == true && context.mounted) {
      context.go(AppRoutes.login);
    }
  }
}

class _SideMenuItemTile extends StatefulWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? badgeText;
  final Color darkBrown;
  final VoidCallback onTap;

  const _SideMenuItemTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.badgeText,
    required this.darkBrown,
    required this.onTap,
  });

  @override
  State<_SideMenuItemTile> createState() => _SideMenuItemTileState();
}

class _SideMenuItemTileState extends State<_SideMenuItemTile> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: _isPressed
              ? widget.darkBrown.withValues(alpha: 0.10)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: widget.darkBrown.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(widget.icon, size: 20, color: widget.darkBrown),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          widget.title,
                          style: GoogleFonts.outfit(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: widget.darkBrown,
                            letterSpacing: -0.2,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (widget.badgeText != null) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFF10B981,
                            ).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            widget.badgeText!,
                            style: GoogleFonts.outfit(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF059669),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (widget.subtitle != null) ...[
                    const SizedBox(height: 1),
                    Text(
                      widget.subtitle!,
                      style: GoogleFonts.outfit(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: widget.darkBrown.withValues(alpha: 0.55),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: widget.darkBrown.withValues(alpha: 0.35),
            ),
          ],
        ),
      ),
    );
  }
}
