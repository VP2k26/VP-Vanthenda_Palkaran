import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:vanthenda_paalkaran/core/routing/app_routes.dart';
import '../../../../../core/database/mock_data.dart';
import '../../../../../core/widgets/manager_scaffold.dart';

part 'analytics_screen.g.dart';

class AnalyticsSummary {
  final int todayDeliveries;
  final int monthDeliveries;
  final double monthLiters;
  final double monthRevenue;
  final int activeCustomers;
  final double pendingAmount;

  const AnalyticsSummary({
    required this.todayDeliveries,
    required this.monthDeliveries,
    required this.monthLiters,
    required this.monthRevenue,
    required this.activeCustomers,
    required this.pendingAmount,
  });
}

@riverpod
Future<AnalyticsSummary> analyticsSummary(AnalyticsSummaryRef ref) async {
  // â”€â”€ DEV MOCK DATA MODE â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  int todayDeliveries = MockDataStore.deliveries.length;
  int monthDeliveries = MockDataStore.deliveries.length * 30;
  double monthLiters = 0;
  double monthRevenue = 0;

  for (final b in MockDataStore.bills) {
    monthLiters += b.totalLiters;
    monthRevenue += b.totalAmount;
  }

  final activeCustomers = MockDataStore.customers.where((c) => c.isActive).length;

  double pendingAmount = 0;
  for (final b in MockDataStore.bills) {
    if (!b.isPaid) {
      pendingAmount += b.amountDue;
    }
  }

  return AnalyticsSummary(
    todayDeliveries: todayDeliveries,
    monthDeliveries: monthDeliveries,
    monthLiters: monthLiters,
    monthRevenue: monthRevenue,
    activeCustomers: activeCustomers,
    pendingAmount: pendingAmount,
  );

  /*
  // â”€â”€ PRODUCTION SUPABASE QUERY (Uncomment when ready) â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  final vendorId = SupabaseService.currentUserId;
  if (vendorId == null) {
    return const AnalyticsSummary(
      todayDeliveries: 0,
      monthDeliveries: 0,
      monthLiters: 0,
      monthRevenue: 0,
      activeCustomers: 0,
      pendingAmount: 0,
    );
  }

  final today = DateTime.now().toIso8601String().split('T')[0];
  final firstOfMonth =
      DateTime(DateTime.now().year, DateTime.now().month, 1)
          .toIso8601String()
          .split('T')[0];

  final results = await Future.wait([
    SupabaseService.client
        .from('deliveries')
        .select('id')
        .eq('vendor_id', vendorId)
        .eq('delivery_date', today),
    SupabaseService.client
        .from('deliveries')
        .select('quantity, total_amount')
        .eq('vendor_id', vendorId)
        .gte('delivery_date', firstOfMonth),
    SupabaseService.client
        .from('customers')
        .select('id')
        .eq('vendor_id', vendorId)
        .eq('is_active', true),
    SupabaseService.client
        .from('bills')
        .select('amount_due')
        .eq('vendor_id', vendorId)
        .eq('is_paid', false),
  ]);

  final todayDeliveries = (results[0] as List).length;
  final monthDeliveries = (results[1] as List).length;

  double monthLiters = 0;
  double monthRevenue = 0;
  for (final d in (results[1] as List)) {
    monthLiters += (d['quantity'] as num).toDouble();
    monthRevenue += (d['total_amount'] as num).toDouble();
  }

  final activeCustomers = (results[2] as List).length;

  double pendingAmount = 0;
  for (final b in (results[3] as List)) {
    pendingAmount += (b['amount_due'] as num).toDouble();
  }

  return AnalyticsSummary(
    todayDeliveries: todayDeliveries,
    monthDeliveries: monthDeliveries,
    monthLiters: monthLiters,
    monthRevenue: monthRevenue,
    activeCustomers: activeCustomers,
    pendingAmount: pendingAmount,
  );
  // â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  */
}

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  static const Color _darkBrown = Color(0xFF3D2314);
  static const Color _mediumBrown = Color(0xFF5A3E2B);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(analyticsSummaryProvider);
    final currentMonthYear = DateFormat('MMMM yyyy').format(DateTime.now());

    return ManagerScaffold(
      title: 'Business Analytics',
      subtitle: 'Volume trends, revenue & growth',
      titleIcon: Icons.analytics_rounded,
      actions: [
        IconButton(
          tooltip: 'Refresh Analytics',
          icon: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3AB),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFECD89D), width: 1),
            ),
            child: const Icon(Icons.refresh_rounded, size: 18, color: _darkBrown),
          ),
          onPressed: () => ref.invalidate(analyticsSummaryProvider),
        ),
      ],
      body: summaryAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: _darkBrown),
        ),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline_rounded, size: 48, color: Color(0xFFDC2626)),
                const SizedBox(height: 12),
                Text(
                  'Could not load analytics data',
                  style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: _darkBrown,
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Retry'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _darkBrown,
                    side: const BorderSide(color: _darkBrown),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () => ref.invalidate(analyticsSummaryProvider),
                ),
              ],
            ),
          ),
        ),
        data: (summary) => SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // â”€â”€ 1. Hero Revenue Performance Card â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFDF5),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFECD89D), width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: _darkBrown.withValues(alpha: 0.05),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(7),
                              decoration: const BoxDecoration(
                                color: Color(0xFFFFF3AB),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.calendar_today_rounded,
                                size: 14,
                                color: _darkBrown,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              currentMonthYear,
                              style: GoogleFonts.outfit(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: _mediumBrown,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F5E9),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFF81C784), width: 0.9),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.trending_up_rounded,
                                size: 13,
                                color: Color(0xFF2E7D32),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'On Track',
                                style: GoogleFonts.outfit(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFF1B5E20),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    Text(
                      'Total Month Revenue',
                      style: GoogleFonts.outfit(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _mediumBrown,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'â‚¹${NumberFormat('#,##0').format(summary.monthRevenue)}',
                      style: GoogleFonts.fraunces(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: _darkBrown,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Volume & Deliveries Highlights bar
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAF6EE),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFEADBCE), width: 0.9),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildMiniStat(
                            label: 'Volume Sold',
                            value: '${summary.monthLiters.toStringAsFixed(1)}L',
                            icon: Icons.water_drop_outlined,
                          ),
                          Container(width: 1, height: 24, color: const Color(0xFFDCCDBE)),
                          _buildMiniStat(
                            label: 'Total Drops',
                            value: '${summary.monthDeliveries}',
                            icon: Icons.local_shipping_outlined,
                          ),
                          Container(width: 1, height: 24, color: const Color(0xFFDCCDBE)),
                          _buildMiniStat(
                            label: 'Active Base',
                            value: '${summary.activeCustomers} Users',
                            icon: Icons.group_outlined,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // â”€â”€ 2. Performance Grid Metrics â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
              Text(
                'Key Operational Metrics',
                style: GoogleFonts.fraunces(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: _darkBrown,
                ),
              ),
              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    child: _AnalyticsCard(
                      label: "Today's Deliveries",
                      value: '${summary.todayDeliveries} Drops',
                      icon: Icons.delivery_dining_rounded,
                      iconBg: const Color(0xFFFFF3AB),
                      iconColor: _darkBrown,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _AnalyticsCard(
                      label: 'Active Customers',
                      value: '${summary.activeCustomers} Active',
                      icon: Icons.groups_rounded,
                      iconBg: const Color(0xFFE8F5E9),
                      iconColor: const Color(0xFF2E7D32),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: _AnalyticsCard(
                      label: 'Month Liters',
                      value: '${summary.monthLiters.toStringAsFixed(1)} Liters',
                      icon: Icons.water_drop_rounded,
                      iconBg: const Color(0xFFE3F2FD),
                      iconColor: const Color(0xFF1976D2),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _AnalyticsCard(
                      label: 'Pending Collection',
                      value: 'â‚¹${NumberFormat('#,##0').format(summary.pendingAmount)}',
                      icon: Icons.receipt_long_rounded,
                      iconBg: const Color(0xFFFFF8E1),
                      iconColor: const Color(0xFFD97706),
                      valueColor: summary.pendingAmount > 0 ? const Color(0xFFD97706) : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // â”€â”€ 3. Forecasting & Intelligence Tools â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
              Text(
                'Forecasting & Smart Tools',
                style: GoogleFonts.fraunces(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: _darkBrown,
                ),
              ),
              const SizedBox(height: 10),

              _ActionCard(
                icon: Icons.trending_up_rounded,
                title: 'Tomorrow Demand Forecast',
                subtitle: "Predict morning & evening quota + emergency extras",
                badgeText: 'Smart Model',
                onTap: () => context.push(AppRoutes.demandForecast),
              ),
              const SizedBox(height: 10),

              _ActionCard(
                icon: Icons.smart_toy_rounded,
                title: 'AI Operations Assistant',
                subtitle: 'Ask questions about customer payment delays & route runs',
                badgeText: 'AI Powered',
                onTap: () => context.push(AppRoutes.aiAssistant),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMiniStat({
    required String label,
    required String value,
    required IconData icon,
  }) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: _mediumBrown),
            const SizedBox(width: 4),
            Text(
              label,
              style: GoogleFonts.outfit(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: _mediumBrown,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: GoogleFonts.outfit(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: _darkBrown,
          ),
        ),
      ],
    );
  }
}

class _AnalyticsCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final Color? valueColor;

  static const Color _darkBrown = Color(0xFF3D2314);
  static const Color _mediumBrown = Color(0xFF5A3E2B);
  static const Color _cardBorder = Color(0xFFEADBCE);

  const _AnalyticsCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _cardBorder, width: 1.1),
        boxShadow: [
          BoxShadow(
            color: _darkBrown.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: GoogleFonts.fraunces(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: valueColor ?? _darkBrown,
              letterSpacing: -0.3,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: GoogleFonts.outfit(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: _mediumBrown,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? badgeText;
  final VoidCallback onTap;

  static const Color _darkBrown = Color(0xFF3D2314);
  static const Color _mediumBrown = Color(0xFF5A3E2B);
  static const Color _cardBorder = Color(0xFFEADBCE);

  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.badgeText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _cardBorder, width: 1.1),
            boxShadow: [
              BoxShadow(
                color: _darkBrown.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3AB),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFECD89D), width: 1),
                ),
                child: Icon(icon, color: _darkBrown, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            style: GoogleFonts.fraunces(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _darkBrown,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (badgeText != null) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFAF6EE),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: const Color(0x334A2E18), width: 0.8),
                            ),
                            child: Text(
                              badgeText!,
                              style: GoogleFonts.outfit(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: _darkBrown,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: GoogleFonts.outfit(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: _mediumBrown,
                        height: 1.25,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                color: _mediumBrown,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

