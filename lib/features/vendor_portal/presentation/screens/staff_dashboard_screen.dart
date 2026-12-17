import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/database/mock_data.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/dairy_design_tokens.dart';
import '../../../../core/widgets/gradient_background.dart';
import '../../data/repositories/delivery_repository.dart';
import '../providers/delivery_provider.dart';

class StaffDashboardScreen extends ConsumerWidget {
  final VoidCallback? onOpenRoute;

  const StaffDashboardScreen({super.key, this.onOpenRoute});

  String _resolveCustomerName(String customerId, int seq) {
    for (final c in MockDataStore.customers) {
      if (c.id == customerId) return c.name;
    }
    return 'Customer #$seq';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deliveriesAsync = ref.watch(deliveryNotifierProvider);
    final activeStaff = ref.watch(activeStaffSessionProvider);
    final dateStr = DateFormat('EEEE, d MMM yyyy').format(DateTime.now());
    final vendor = MockDataStore.vendors.first;
    final staffDisplayName = activeStaff?.name ?? 'Muthu K · Delivery Partner';
    final initials = (activeStaff?.name ?? 'MK')
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0].toUpperCase())
        .join();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GradientBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Compact Staff Header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(
                  DairySpacing.screenMargin,
                  DairySpacing.sm,
                  DairySpacing.sm,
                  DairySpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: DairyColors.goldAccent.withValues(alpha: 0.45),
                  border: const Border(
                    bottom: BorderSide(color: DairyColors.border, width: 1),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: DairyColors.primary,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        initials.isEmpty ? 'MK' : initials,
                        style: DairyTypography.body(
                          color: DairyColors.surfaceSolid,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            staffDisplayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: DairyTypography.heading(fontSize: 17),
                          ),
                          Text(
                            '${vendor.businessName} · $dateStr',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: DairyTypography.body(
                              color: DairyColors.textMuted,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        IconButton(
                          tooltip: 'Staff Notifications',
                          constraints: const BoxConstraints(
                            minWidth: DairySpacing.minTouchTarget,
                            minHeight: DairySpacing.minTouchTarget,
                          ),
                          icon: const Icon(
                            Icons.notifications_outlined,
                            color: DairyColors.primary,
                          ),
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            context.push(AppRoutes.staffNotifications);
                          },
                        ),
                        Positioned(
                          top: 11,
                          right: 11,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: DairyColors.errorFg,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              Expanded(
                child: deliveriesAsync.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: DairyColors.primary),
                  ),
                  error: (_, __) => Center(
                    child: ElevatedButton(
                      onPressed: () => ref
                          .read(deliveryNotifierProvider.notifier)
                          .loadTodaysDeliveries(),
                      child: const Text('Retry'),
                    ),
                  ),
                  data: (rawDeliveries) {
                    final deliveries = activeStaff == null
                        ? rawDeliveries
                        : rawDeliveries
                            .where((d) => d.staffId == activeStaff.id)
                            .toList();
                    final doneCount =
                        deliveries.where((d) => d.isDelivered).length;
                    final totalCount = deliveries.length;
                    final doneLiters = deliveries
                        .where((d) => d.isDelivered)
                        .fold<double>(0, (s, d) => s + d.effectiveQuantity);
                    final targetLiters = deliveries.fold<double>(
                      0,
                      (s, d) => s + d.effectiveQuantity,
                    );
                    final progress = targetLiters > 0
                        ? (doneLiters / targetLiters).clamp(0.0, 1.0)
                        : 0.0;
                    final morningStops =
                        deliveries.where((d) => d.session == 'morning').length;
                    final eveningStops =
                        deliveries.where((d) => d.session == 'evening').length;
                    final extraCount =
                        deliveries.where((d) => d.isExtraMilk).length;
                    final vacationCount =
                        deliveries.where((d) => d.isOnVacation).length;
                    final pendingSync = deliveries
                        .where((d) => d.syncStatus != 'Synced')
                        .length;

                    return RefreshIndicator(
                      color: DairyColors.primary,
                      onRefresh: () => ref
                          .read(deliveryNotifierProvider.notifier)
                          .loadTodaysDeliveries(),
                      child: ListView(
                        padding: const EdgeInsets.all(DairySpacing.screenMargin),
                        children: [
                          // Hero Dispatch Card
                          Container(
                            padding: const EdgeInsets.all(
                              DairySpacing.screenMargin,
                            ),
                            decoration: BoxDecoration(
                              gradient: DairyColors.primaryRadialGradient,
                              borderRadius: BorderRadius.circular(
                                DairySpacing.cardRadius,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: DairyColors.primaryShadow,
                                  blurRadius: 12,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        "Today's Shift Dispatch",
                                        style: DairyTypography.body(
                                          color: Colors.white
                                              .withValues(alpha: 0.85),
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: DairyColors.goldAccent
                                            .withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(
                                          DairySpacing.pillRadius,
                                        ),
                                      ),
                                      child: Text(
                                        '$doneCount / $totalCount Stops',
                                        style: DairyTypography.money(
                                          color: DairyColors.goldAccent,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    '${doneLiters.toStringAsFixed(1)} L / ${targetLiters.toStringAsFixed(1)} L',
                                    style: DairyTypography.money(
                                      color: Colors.white,
                                      fontSize: 26,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: progress,
                                    minHeight: 7,
                                    backgroundColor:
                                        Colors.white.withValues(alpha: 0.16),
                                    valueColor:
                                        const AlwaysStoppedAnimation<Color>(
                                      DairyColors.goldAccent,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      HapticFeedback.lightImpact();
                                      if (onOpenRoute != null) {
                                        onOpenRoute!();
                                      }
                                    },
                                    style: ElevatedButton.styleFrom(
                                      minimumSize: const Size(
                                        double.infinity,
                                        DairySpacing.minTouchTarget,
                                      ),
                                      backgroundColor: DairyColors.goldAccent,
                                      foregroundColor: DairyColors.primary,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                          DairySpacing.controlRadius,
                                        ),
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.local_shipping_rounded,
                                      size: 18,
                                    ),
                                    label: Text(
                                      doneCount == 0
                                          ? 'Start Delivery Route'
                                          : 'Resume Route (${totalCount - doneCount} left)',
                                      style: DairyTypography.body(
                                        color: DairyColors.primary,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: DairySpacing.md),

                          // Shift Breakdown Cards
                          Row(
                            children: [
                              Expanded(
                                child: _StatTile(
                                  icon: Icons.wb_sunny_outlined,
                                  label: 'Morning Shift',
                                  value: '$morningStops stops',
                                ),
                              ),
                              const SizedBox(width: DairySpacing.cardGap),
                              Expanded(
                                child: _StatTile(
                                  icon: Icons.nights_stay_outlined,
                                  label: 'Evening Shift',
                                  value: '$eveningStops stops',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: DairySpacing.cardGap),
                          Row(
                            children: [
                              Expanded(
                                child: _StatTile(
                                  icon: Icons.bolt_rounded,
                                  label: 'Extra Milk',
                                  value: '$extraCount orders',
                                ),
                              ),
                              const SizedBox(width: DairySpacing.cardGap),
                              Expanded(
                                child: _StatTile(
                                  icon: Icons.cloud_upload_outlined,
                                  label: 'Pending Sync',
                                  value: '$pendingSync items',
                                  subLabel: '$vacationCount paused',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: DairySpacing.lg),

                          // Recent Activity Preview
                          Text(
                            'Route Highlights',
                            style: DairyTypography.heading(fontSize: 17),
                          ),
                          const SizedBox(height: DairySpacing.sm),
                          if (deliveries.isEmpty)
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: DairyColors.surface,
                                borderRadius: BorderRadius.circular(
                                  DairySpacing.cardRadius,
                                ),
                                border: Border.all(color: DairyColors.border),
                              ),
                              child: Text(
                                'No stops assigned today.',
                                textAlign: TextAlign.center,
                                style: DairyTypography.body(
                                  color: DairyColors.textMuted,
                                ),
                              ),
                            )
                          else
                            ...deliveries.take(3).map((DeliveryModel d) {
                              final name =
                                  _resolveCustomerName(d.customerId, d.routeSequence);
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: DairyColors.surface,
                                    borderRadius: BorderRadius.circular(
                                      DairySpacing.cardRadius,
                                    ),
                                    border:
                                        Border.all(color: DairyColors.border),
                                  ),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 16,
                                        backgroundColor: d.isDelivered
                                            ? DairyColors.paidBg
                                            : DairyColors.surfaceMuted,
                                        child: Text(
                                          '${d.routeSequence}',
                                          style: DairyTypography.money(
                                            fontSize: 12,
                                            color: d.isDelivered
                                                ? DairyColors.paidFg
                                                : DairyColors.primary,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: DairyTypography.body(
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            Text(
                                              d.streetNote ?? d.session,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: DairyTypography.body(
                                                color: DairyColors.textMuted,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${d.effectiveQuantity.toStringAsFixed(1)} L',
                                        style: DairyTypography.money(
                                          fontSize: 13.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String? subLabel;

  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    this.subLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: DairyColors.surface,
        borderRadius: BorderRadius.circular(DairySpacing.cardRadius),
        border: Border.all(color: DairyColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: DairyColors.primaryMedium),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DairyTypography.body(
                    color: DairyColors.textMuted,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: DairyTypography.money(
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (subLabel != null) ...[
            const SizedBox(height: 2),
            Text(
              subLabel!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: DairyTypography.body(
                color: DairyColors.textMuted,
                fontSize: 11,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
