import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/database/mock_data.dart';
import '../../../../core/database/supabase_service.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/dairy_design_tokens.dart';
import '../../../../core/widgets/gradient_background.dart';
import '../../../manager_portal/data/repositories/customer_repository.dart';
import '../../data/repositories/delivery_repository.dart';
import '../providers/delivery_provider.dart';
import '../widgets/staff_portal_widgets.dart';

class StaffHomeScreen extends ConsumerStatefulWidget {
  final VoidCallback? onReturnToDashboard;
  final VoidCallback? onViewHistory;

  const StaffHomeScreen({
    super.key,
    this.onReturnToDashboard,
    this.onViewHistory,
  });

  @override
  ConsumerState<StaffHomeScreen> createState() => _StaffHomeScreenState();
}

class _StaffHomeScreenState extends ConsumerState<StaffHomeScreen> {
  bool _isMapView = true;
  String _selectedSession = 'all'; // 'all' | 'morning' | 'evening'
  int _selectedStopIndex = 0;
  SyncUiState? _syncStateOverride;
  DateTime _lastSyncedAt = DateTime.now();

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(deliveryNotifierProvider.notifier).loadTodaysDeliveries(),
    );
  }

  CustomerModel _resolveCustomer(DeliveryModel d) {
    return MockDataStore.customers.firstWhere(
      (c) => c.id == d.customerId,
      orElse: () => CustomerModel(
        id: d.customerId,
        vendorId: d.vendorId,
        name: d.customerId.length > 6
            ? 'Customer #${d.customerId.substring(0, 6)}'
            : 'Customer #${d.customerId}',
        phone: '',
        address: d.streetNote ?? '',
        area: '',
        defaultMorningQty: 0,
        defaultEveningQty: 0,
        milkTypeId: d.milkTypeId,
        isActive: true,
        createdAt: DateTime.now(),
      ),
    );
  }

  String _resolveMilkName(String milkTypeId) {
    for (final m in MockDataStore.milkTypes) {
      if (m.id == milkTypeId) return m.name;
    }
    return 'Milk';
  }

  Future<void> _openEntrySheet(
    DeliveryModel stop,
    CustomerModel customer,
    String milkName,
  ) async {
    final result = await DeliveryEntrySheet.show(
      context,
      delivery: stop,
      customerName: customer.name,
      address: stop.streetNote ??
          (customer.area.isNotEmpty
              ? '${customer.address}, ${customer.area}'
              : customer.address),
      milkTypeName: milkName,
    );
    if (result == null) return;
    await ref.read(deliveryNotifierProvider.notifier).recordDeliveryDetails(
          deliveryId: stop.id,
          deliveredQuantity: result.deliveredQuantity,
          extraMilkQty: result.extraMilkQty,
          isDelivered: result.status == DeliveryEntryStatus.delivered,
          isSkipped: result.status == DeliveryEntryStatus.skipped,
          isOnVacation: result.status == DeliveryEntryStatus.vacation,
          skipReason: result.skipReason,
          deliveryNote: result.deliveryNote,
        );
  }

  Future<void> _makePhoneCall(String phone) async {
    final clean = phone.replaceAll(RegExp(r'\D'), '');
    if (clean.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: clean);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _openWhatsApp(String phone, String name) async {
    final clean = phone.replaceAll(RegExp(r'\D'), '');
    if (clean.isEmpty) return;
    final text = Uri.encodeComponent(
      'Vanakkam $name! Vanthenda Paalkaran delivery is approaching your door now.',
    );
    final uri = Uri.parse('https://wa.me/91$clean?text=$text');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final deliveriesState = ref.watch(deliveryNotifierProvider);
    final dateStr = DateFormat('d MMM yyyy').format(DateTime.now());

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GradientBackground(
        child: SafeArea(
          child: deliveriesState.when(
            loading: () => const Center(
              child: CircularProgressIndicator(color: DairyColors.primary),
            ),
            error: (e, _) => _ErrorView(
              onRetry: () => ref
                  .read(deliveryNotifierProvider.notifier)
                  .loadTodaysDeliveries(),
            ),
            data: (rawDeliveries) {
              final activeStaff = ref.watch(activeStaffSessionProvider);
              final allDeliveries = activeStaff == null
                  ? rawDeliveries
                  : rawDeliveries
                      .where((d) => d.staffId == activeStaff.id)
                      .toList();
              final morningCount = allDeliveries
                  .where((d) => d.session == 'morning')
                  .length;
              final eveningCount = allDeliveries
                  .where((d) => d.session == 'evening')
                  .length;

              final filtered = _selectedSession == 'all'
                  ? allDeliveries
                  : allDeliveries
                        .where((d) => d.session == _selectedSession)
                        .toList();

              final doneCount = allDeliveries
                  .where((d) => d.isDelivered)
                  .length;
              final doneLiters = allDeliveries
                  .where((d) => d.isDelivered)
                  .fold<double>(0, (s, d) => s + d.effectiveQuantity);
              final totalLiters = allDeliveries.fold<double>(
                0,
                (s, d) => s + d.effectiveQuantity,
              );
              final pendingSyncCount = allDeliveries
                  .where((d) => d.syncStatus != 'Synced')
                  .length;
              final effectiveSyncState = _syncStateOverride ??
                  (pendingSyncCount > 0
                      ? SyncUiState.pending
                      : SyncUiState.synced);

              return Column(
                children: [
                  _RouteHeader(
                    dateStr: dateStr,
                    doneCount: doneCount,
                    totalCount: allDeliveries.length,
                    doneLiters: doneLiters,
                    totalLiters: totalLiters,
                    syncState: effectiveSyncState,
                    pendingSyncCount: pendingSyncCount,
                    onSyncTap: () => SyncStatusSheet.show(
                      context,
                      state: effectiveSyncState,
                      pendingCount: pendingSyncCount,
                      lastSyncedAt: _lastSyncedAt,
                      onRetrySync: () {
                        setState(() {
                          _syncStateOverride = SyncUiState.synced;
                          _lastSyncedAt = DateTime.now();
                        });
                      },
                      onPreviewStateChanged: (next) {
                        setState(() => _syncStateOverride = next);
                      },
                    ),
                    onTrackerTap: () => context.push(AppRoutes.deliveryTracker),
                    onSignOutTap: () => _confirmSignOut(context),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      DairySpacing.screenMargin,
                      DairySpacing.sm,
                      DairySpacing.screenMargin,
                      DairySpacing.sm,
                    ),
                    child: Column(
                      children: [
                        _ViewToggleBar(
                          isMapView: _isMapView,
                          onChanged: (isMap) {
                            HapticFeedback.selectionClick();
                            setState(() => _isMapView = isMap);
                          },
                        ),
                        const SizedBox(height: DairySpacing.sm),
                        _SessionFilterRow(
                          selectedSession: _selectedSession,
                          allCount: allDeliveries.length,
                          morningCount: morningCount,
                          eveningCount: eveningCount,
                          onChanged: (session) {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _selectedSession = session;
                              _selectedStopIndex = 0;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: filtered.isEmpty
                        ? _EmptyRouteView(
                            onRefresh: () => ref
                                .read(deliveryNotifierProvider.notifier)
                                .loadTodaysDeliveries(),
                          )
                        : _isMapView
                        ? _buildMapContent(filtered)
                        : _buildListContent(filtered),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildMapContent(List<DeliveryModel> stops) {
    final completedCount = stops.where((d) => d.isDelivered).length;
    final skippedCount = stops.where((d) => d.isSkipped).length;
    final vacationCount = stops.where((d) => d.isOnVacation).length;
    final remainingCount = stops
        .where((d) => !d.isDelivered && !d.isOnVacation && !d.isSkipped)
        .length;
    final deliveredMilk = stops
        .where((d) => d.isDelivered)
        .fold<double>(0, (s, d) => s + d.effectiveQuantity);
    final pendingSync = stops.where((d) => d.syncStatus != 'Synced').length;

    // Pick next pending stop as default focus if index out of range
    int focusIndex = _selectedStopIndex;
    if (focusIndex < 0 || focusIndex >= stops.length) {
      focusIndex = stops.indexWhere((d) => !d.isDelivered && !d.isOnVacation);
      if (focusIndex == -1) focusIndex = 0;
    }

    final activeStop = stops[focusIndex];
    final activeCustomer = _resolveCustomer(activeStop);
    final activeMilkName = _resolveMilkName(activeStop.milkTypeId);

    final upcomingStops = stops
        .where(
          (d) => !d.isDelivered && !d.isOnVacation && d.id != activeStop.id,
        )
        .take(2)
        .toList();

    final estKm = (stops.length * 0.6).toStringAsFixed(1);
    final estMins = (remainingCount * 4).clamp(0, 180);

    return RefreshIndicator(
      color: DairyColors.primary,
      onRefresh: () =>
          ref.read(deliveryNotifierProvider.notifier).loadTodaysDeliveries(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          DairySpacing.screenMargin,
          0,
          DairySpacing.screenMargin,
          DairySpacing.lg,
        ),
        children: [
          if (remainingCount == 0 && stops.isNotEmpty) ...[
            RouteCompletionCard(
              totalStops: stops.length,
              deliveredStops: completedCount,
              skippedStops: skippedCount,
              vacationStops: vacationCount,
              remainingStops: remainingCount,
              totalMilkDelivered: deliveredMilk,
              pendingSyncCount: pendingSync,
              onReturnToDashboard: widget.onReturnToDashboard ??
                  () => context.go(AppRoutes.dashboard),
              onViewHistory: widget.onViewHistory ??
                  () => context.push(AppRoutes.deliveryTracker),
            ),
            const SizedBox(height: DairySpacing.md),
          ],
          // Interactive Route Map Canvas
          Container(
            height: 220,
            decoration: BoxDecoration(
              color: const Color(0xFFF3ECD8),
              borderRadius: BorderRadius.circular(DairySpacing.cardRadius),
              border: Border.all(color: DairyColors.border, width: 1),
              boxShadow: const [
                BoxShadow(
                  color: DairyColors.cardShadow,
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _RouteMapPainter(
                      stops: stops,
                      selectedIndex: focusIndex,
                    ),
                  ),
                ),
                // Tappable Stop Pins overlay
                LayoutBuilder(
                  builder: (context, constraints) {
                    final points = _computeStopOffsets(
                      stops.length,
                      constraints.maxWidth,
                      constraints.maxHeight,
                    );
                    return Stack(
                      children: List.generate(stops.length, (i) {
                        final stop = stops[i];
                        final pt = points[i];
                        final isSelected = i == focusIndex;
                        final isDone = stop.isDelivered;

                        return Positioned(
                          left: pt.dx - 16,
                          top: pt.dy - 16,
                          child: GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedStopIndex = i);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: isSelected ? 34 : 28,
                              height: isSelected ? 34 : 28,
                              decoration: BoxDecoration(
                                color: isDone
                                    ? DairyColors.paidFg
                                    : isSelected
                                    ? DairyColors.primary
                                    : DairyColors.surfaceSolid,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected
                                      ? DairyColors.goldAccent
                                      : DairyColors.primary,
                                  width: isSelected ? 2.5 : 1.5,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x28000000),
                                    blurRadius: 6,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: isDone
                                  ? const Icon(
                                      Icons.check_rounded,
                                      size: 16,
                                      color: Colors.white,
                                    )
                                  : Text(
                                      '${stop.routeSequence}',
                                      style: DairyTypography.money(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: isSelected
                                            ? Colors.white
                                            : DairyColors.primary,
                                      ),
                                    ),
                            ),
                          ),
                        );
                      }),
                    );
                  },
                ),
                // Recenter to next pending stop
                Positioned(
                  right: 10,
                  bottom: 10,
                  child: Material(
                    color: DairyColors.surfaceSolid,
                    shape: const CircleBorder(),
                    elevation: 2,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        final nextIdx = stops.indexWhere(
                          (d) => !d.isDelivered && !d.isOnVacation,
                        );
                        setState(() {
                          _selectedStopIndex = nextIdx == -1 ? 0 : nextIdx;
                        });
                      },
                      child: const SizedBox(
                        width: 40,
                        height: 40,
                        child: Icon(
                          Icons.near_me_rounded,
                          color: DairyColors.primary,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: DairySpacing.sm),

          // 4-Stat Route Summary Strip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: DairyColors.surface,
              borderRadius: BorderRadius.circular(DairySpacing.cardRadius),
              border: Border.all(color: DairyColors.border, width: 1),
            ),
            child: Row(
              children: [
                _RouteStatItem(
                  icon: Icons.route_outlined,
                  value: '$estKm km',
                  label: 'Distance',
                ),
                _RouteStatItem(
                  icon: Icons.schedule_rounded,
                  value: '$estMins min',
                  label: 'Est. Time',
                ),
                _RouteStatItem(
                  icon: Icons.check_circle_outline,
                  value: '$completedCount',
                  label: 'Completed',
                  valueColor: DairyColors.paidFg,
                ),
                _RouteStatItem(
                  icon: Icons.radio_button_unchecked,
                  value: '$remainingCount',
                  label: 'Remaining',
                ),
              ],
            ),
          ),
          const SizedBox(height: DairySpacing.md),

          // Active / Next Stop Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: DairyColors.surface,
              borderRadius: BorderRadius.circular(DairySpacing.cardRadius),
              border: Border.all(color: DairyColors.border, width: 1),
              boxShadow: const [
                BoxShadow(
                  color: DairyColors.cardShadow,
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: DairyColors.goldAccent.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(
                            DairySpacing.pillRadius,
                          ),
                        ),
                        child: Text(
                          activeStop.isDelivered
                              ? 'Completed • #${activeStop.routeSequence}'
                              : 'Next Stop • #${activeStop.routeSequence}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: DairyTypography.body(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: DairyColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(
                          DairySpacing.pillRadius,
                        ),
                      ),
                      child: Text(
                        activeStop.session.toUpperCase(),
                        maxLines: 1,
                        softWrap: false,
                        style: DairyTypography.body(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: DairyColors.primaryMedium,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: DairySpacing.sm),
                Text(
                  activeCustomer.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DairyTypography.heading(fontSize: 18),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: DairyColors.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        activeStop.streetNote ??
                            (activeCustomer.area.isNotEmpty
                                ? '${activeCustomer.address}, ${activeCustomer.area}'
                                : activeCustomer.address),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: DairyTypography.body(
                          color: DairyColors.textMuted,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: DairySpacing.md),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: DairyColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(
                          DairySpacing.pillRadius,
                        ),
                      ),
                      child: Text(
                        '${activeStop.effectiveQuantity.toStringAsFixed(1)}L $activeMilkName',
                        style: DairyTypography.money(fontSize: 13),
                      ),
                    ),
                    Text(
                      '₹${activeStop.effectiveAmount.toStringAsFixed(0)}',
                      style: DairyTypography.money(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: DairySpacing.md),
                Row(
                  children: [
                    if (activeCustomer.phone.isNotEmpty) ...[
                      _IconSquareButton(
                        icon: Icons.call_outlined,
                        tooltip: 'Call customer',
                        onTap: () => _makePhoneCall(activeCustomer.phone),
                      ),
                      const SizedBox(width: 8),
                      _IconSquareButton(
                        icon: Icons.chat_bubble_outline_rounded,
                        tooltip: 'WhatsApp customer',
                        color: DairyColors.paidFg,
                        onTap: () => _openWhatsApp(
                          activeCustomer.phone,
                          activeCustomer.name,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    _IconSquareButton(
                      icon: Icons.edit_note_rounded,
                      tooltip: 'Record or edit delivery',
                      onTap: () => _openEntrySheet(
                        activeStop,
                        activeCustomer,
                        activeMilkName,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: DairySpacing.minTouchTarget,
                        ),
                        child: ElevatedButton.icon(
                          onPressed: activeStop.isOnVacation
                              ? null
                              : () async {
                                  HapticFeedback.lightImpact();
                                  await ref
                                      .read(deliveryNotifierProvider.notifier)
                                      .toggleDelivery(activeStop.id);
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: activeStop.isDelivered
                                ? DairyColors.paidFg
                                : DairyColors.primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                DairySpacing.controlRadius,
                              ),
                            ),
                          ),
                          icon: Icon(
                            activeStop.isDelivered
                                ? Icons.check_circle_rounded
                                : Icons.near_me_rounded,
                            size: 17,
                          ),
                          label: Text(
                            activeStop.isOnVacation
                                ? 'Paused (Vacation)'
                                : activeStop.isDelivered
                                ? 'Delivered (Tap to Undo)'
                                : 'Complete Stop',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: DairyTypography.body(
                              color: Colors.white,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          if (upcomingStops.isNotEmpty) ...[
            const SizedBox(height: DairySpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Upcoming Stops (Next ${upcomingStops.length})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DairyTypography.body(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () => setState(() => _isMapView = false),
                  child: Text(
                    'View All ($remainingCount) →',
                    maxLines: 1,
                    softWrap: false,
                    style: DairyTypography.body(
                      color: DairyColors.paidFg,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            Container(
              decoration: BoxDecoration(
                color: DairyColors.surface,
                borderRadius: BorderRadius.circular(DairySpacing.cardRadius),
                border: Border.all(color: DairyColors.border, width: 1),
              ),
              child: Column(
                children: List.generate(upcomingStops.length, (i) {
                  final u = upcomingStops[i];
                  final cust = _resolveCustomer(u);
                  return Column(
                    children: [
                      ListTile(
                        dense: true,
                        onTap: () {
                          final idx = stops.indexWhere((s) => s.id == u.id);
                          if (idx != -1) {
                            setState(() => _selectedStopIndex = idx);
                          }
                        },
                        leading: CircleAvatar(
                          radius: 14,
                          backgroundColor: DairyColors.surfaceMuted,
                          child: Text(
                            '${u.routeSequence}',
                            style: DairyTypography.money(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        title: Text(
                          cust.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: DairyTypography.body(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          u.streetNote ?? cust.address,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: DairyTypography.body(
                            color: DairyColors.textMuted,
                            fontSize: 11.5,
                          ),
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${u.effectiveQuantity.toStringAsFixed(1)}L',
                              style: DairyTypography.money(fontSize: 12.5),
                            ),
                            Text(
                              '₹${u.effectiveAmount.toStringAsFixed(0)}',
                              style: DairyTypography.money(
                                color: DairyColors.textMuted,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (i < upcomingStops.length - 1)
                        const Divider(
                          height: 1,
                          color: DairyColors.borderSubtle,
                        ),
                    ],
                  );
                }),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildListContent(List<DeliveryModel> stops) {
    return RefreshIndicator(
      color: DairyColors.primary,
      onRefresh: () =>
          ref.read(deliveryNotifierProvider.notifier).loadTodaysDeliveries(),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(
          DairySpacing.screenMargin,
          0,
          DairySpacing.screenMargin,
          DairySpacing.lg,
        ),
        itemCount: stops.length,
        separatorBuilder: (_, __) =>
            const SizedBox(height: DairySpacing.cardGap),
        itemBuilder: (context, i) {
          final d = stops[i];
          final cust = _resolveCustomer(d);
          final milkName = _resolveMilkName(d.milkTypeId);
          final isDone = d.isDelivered;
          final isSkipped = d.isSkipped;
          final isPartial = d.isPartialDelivery;

          return Material(
            color: DairyColors.surface,
            borderRadius: BorderRadius.circular(DairySpacing.cardRadius),
            child: InkWell(
              onTap: () => _openEntrySheet(d, cust, milkName),
              borderRadius: BorderRadius.circular(DairySpacing.cardRadius),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(DairySpacing.cardRadius),
                  border: Border.all(
                    color: isDone
                        ? DairyColors.paidFg.withValues(alpha: 0.35)
                        : isSkipped
                        ? DairyColors.errorFg.withValues(alpha: 0.35)
                        : DairyColors.border,
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: isDone
                            ? DairyColors.paidBg
                            : isSkipped
                            ? DairyColors.errorBg
                            : DairyColors.surfaceMuted,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: isDone
                          ? const Icon(
                              Icons.check_rounded,
                              color: DairyColors.paidFg,
                              size: 18,
                            )
                          : isSkipped
                          ? const Icon(
                              Icons.block_rounded,
                              color: DairyColors.errorFg,
                              size: 18,
                            )
                          : Text(
                              '${d.routeSequence}',
                              style: DairyTypography.money(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            cust.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: DairyTypography.body(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${d.effectiveQuantity.toStringAsFixed(1)}L $milkName · ${d.session}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: DairyTypography.body(
                              color: DairyColors.textMuted,
                              fontSize: 12,
                            ),
                          ),
                          if (isSkipped || isPartial) ...[
                            const SizedBox(height: 3),
                            Text(
                              isSkipped
                                  ? (d.skipReason != null &&
                                            d.skipReason!.isNotEmpty
                                        ? 'Skipped · ${d.skipReason}'
                                        : 'Skipped')
                                  : 'Partial (${d.effectiveQuantity.toStringAsFixed(1)}L of ${d.quantity.toStringAsFixed(1)}L)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: DairyTypography.body(
                                color: isSkipped
                                    ? DairyColors.errorFg
                                    : DairyColors.partialFg,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                          if ((d.streetNote ?? cust.area).isNotEmpty)
                            Text(
                              d.streetNote ?? cust.area,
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
                    const SizedBox(width: 8),
                    if (d.isOnVacation)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: DairyColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(
                            DairySpacing.pillRadius,
                          ),
                        ),
                        child: Text(
                          'Paused',
                          style: DairyTypography.body(
                            color: DairyColors.textMuted,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      )
                    else if (isSkipped)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: DairyColors.errorBg,
                          borderRadius: BorderRadius.circular(
                            DairySpacing.pillRadius,
                          ),
                        ),
                        child: Text(
                          'Skipped',
                          style: DairyTypography.body(
                            color: DairyColors.errorFg,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      )
                    else
                      ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: DairySpacing.minTouchTarget,
                        ),
                        child: ElevatedButton(
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            ref
                                .read(deliveryNotifierProvider.notifier)
                                .toggleDelivery(d.id);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isDone
                                ? DairyColors.paidBg
                                : DairyColors.primary,
                            foregroundColor: isDone
                                ? DairyColors.paidFg
                                : Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                DairySpacing.controlRadius,
                              ),
                            ),
                          ),
                          child: Text(
                            isDone ? 'Done' : 'Deliver',
                            style: DairyTypography.body(
                              color: isDone ? DairyColors.paidFg : Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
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
          'Are you sure you want to sign out?',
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
      await SupabaseService.auth.signOut();
      if (context.mounted) context.go(AppRoutes.login);
    }
  }
}

List<Offset> _computeStopOffsets(int count, double width, double height) {
  if (count <= 0) return const [];
  const padX = 36.0;
  const padY = 34.0;
  final usableW = (width - padX * 2).clamp(40.0, width);
  final usableH = (height - padY * 2).clamp(40.0, height);
  return List.generate(count, (i) {
    final t = count == 1 ? 0.5 : i / (count - 1);
    final x = padX + usableW * t;
    final y = padY + usableH * (0.5 + 0.34 * math.sin(t * math.pi * 2.1));
    return Offset(x, y);
  });
}

class _RouteMapPainter extends CustomPainter {
  final List<DeliveryModel> stops;
  final int selectedIndex;

  _RouteMapPainter({required this.stops, required this.selectedIndex});

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = const Color(0xFFE4DAC1)
      ..strokeWidth = 1.2;

    // Subtle street grid lines
    for (double x = 28; x < size.width; x += 48) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 24; y < size.height; y += 44) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Green park block
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.35, size.height * 0.42, 76, 44),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFFD9E9D0),
    );

    final pts = _computeStopOffsets(stops.length, size.width, size.height);
    if (pts.length >= 2) {
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (int i = 1; i < pts.length; i++) {
        final prev = pts[i - 1];
        final curr = pts[i];
        final midX = (prev.dx + curr.dx) / 2;
        path.cubicTo(midX, prev.dy, midX, curr.dy, curr.dx, curr.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = DairyColors.paidFg
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RouteMapPainter oldDelegate) =>
      oldDelegate.stops.length != stops.length ||
      oldDelegate.selectedIndex != selectedIndex;
}

class _RouteHeader extends StatelessWidget {
  final String dateStr;
  final int doneCount;
  final int totalCount;
  final double doneLiters;
  final double totalLiters;
  final SyncUiState syncState;
  final int pendingSyncCount;
  final VoidCallback onSyncTap;
  final VoidCallback onTrackerTap;
  final VoidCallback onSignOutTap;

  const _RouteHeader({
    required this.dateStr,
    required this.doneCount,
    required this.totalCount,
    required this.doneLiters,
    required this.totalLiters,
    required this.syncState,
    required this.pendingSyncCount,
    required this.onSyncTap,
    required this.onTrackerTap,
    required this.onSignOutTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Today's Route",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DairyTypography.heading(fontSize: 19),
                ),
                Text(
                  '$dateStr · $doneCount/$totalCount stops · ${doneLiters.toStringAsFixed(1)}L / ${totalLiters.toStringAsFixed(1)}L',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DairyTypography.money(
                    color: DairyColors.textMuted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          SyncPillBadge(
            state: syncState,
            pendingCount: pendingSyncCount,
            onTap: onSyncTap,
          ),
          IconButton(
            tooltip: 'Live Map Tracker',
            constraints: const BoxConstraints(
              minWidth: DairySpacing.minTouchTarget,
              minHeight: DairySpacing.minTouchTarget,
            ),
            icon: const Icon(
              Icons.map_outlined,
              color: DairyColors.primary,
              size: 20,
            ),
            onPressed: onTrackerTap,
          ),
          IconButton(
            tooltip: 'Sign Out',
            constraints: const BoxConstraints(
              minWidth: DairySpacing.minTouchTarget,
              minHeight: DairySpacing.minTouchTarget,
            ),
            icon: const Icon(
              Icons.logout_rounded,
              color: DairyColors.primary,
              size: 20,
            ),
            onPressed: onSignOutTap,
          ),
        ],
      ),
    );
  }
}

class _ViewToggleBar extends StatelessWidget {
  final bool isMapView;
  final ValueChanged<bool> onChanged;

  const _ViewToggleBar({required this.isMapView, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: DairyColors.surfaceSolid,
        borderRadius: BorderRadius.circular(DairySpacing.controlRadius),
        border: Border.all(color: DairyColors.border, width: 1),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ToggleSegment(
              icon: Icons.location_on_outlined,
              label: 'Map View',
              selected: isMapView,
              onTap: () => onChanged(true),
            ),
          ),
          Expanded(
            child: _ToggleSegment(
              icon: Icons.format_list_bulleted_rounded,
              label: 'List View',
              selected: !isMapView,
              onTap: () => onChanged(false),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleSegment extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ToggleSegment({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 40),
      child: Material(
        color: selected ? DairyColors.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(DairySpacing.pillRadius + 2),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(DairySpacing.pillRadius + 2),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 16,
                    color: selected ? Colors.white : DairyColors.primaryMedium,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    style: DairyTypography.body(
                      color: selected
                          ? Colors.white
                          : DairyColors.primaryMedium,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SessionFilterRow extends StatelessWidget {
  final String selectedSession;
  final int allCount;
  final int morningCount;
  final int eveningCount;
  final ValueChanged<String> onChanged;

  const _SessionFilterRow({
    required this.selectedSession,
    required this.allCount,
    required this.morningCount,
    required this.eveningCount,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SessionChip(
            label: 'All ($allCount)',
            selected: selectedSession == 'all',
            onTap: () => onChanged('all'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _SessionChip(
            label: 'Morning ($morningCount)',
            selected: selectedSession == 'morning',
            onTap: () => onChanged('morning'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _SessionChip(
            label: 'Evening ($eveningCount)',
            selected: selectedSession == 'evening',
            onTap: () => onChanged('evening'),
          ),
        ),
      ],
    );
  }
}

class _SessionChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SessionChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: DairySpacing.minTouchTarget),
      child: Material(
        color: selected ? DairyColors.primaryMedium : DairyColors.surfaceSolid,
        borderRadius: BorderRadius.circular(DairySpacing.controlRadius),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(DairySpacing.controlRadius),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(DairySpacing.controlRadius),
              border: Border.all(
                color: selected
                    ? DairyColors.primaryMedium
                    : DairyColors.border,
              ),
            ),
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: DairyTypography.money(
                  color: selected ? Colors.white : DairyColors.textMuted,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RouteStatItem extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color? valueColor;

  const _RouteStatItem({
    required this.icon,
    required this.value,
    required this.label,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 13, color: valueColor ?? DairyColors.primary),
                const SizedBox(width: 3),
                Text(
                  value,
                  style: DairyTypography.money(
                    color: valueColor ?? DairyColors.primary,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: DairyTypography.body(
              color: DairyColors.textMuted,
              fontSize: 10.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _IconSquareButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final Color? color;

  const _IconSquareButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(DairySpacing.controlRadius),
        child: Container(
          width: DairySpacing.minTouchTarget,
          height: DairySpacing.minTouchTarget,
          decoration: BoxDecoration(
            color: DairyColors.surfaceSolid,
            borderRadius: BorderRadius.circular(DairySpacing.controlRadius),
            border: Border.all(color: DairyColors.border),
          ),
          child: Icon(icon, size: 19, color: color ?? DairyColors.primary),
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final VoidCallback onRetry;

  const _ErrorView({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 44, color: DairyColors.errorFg),
          const SizedBox(height: 12),
          Text('Could not load deliveries', style: DairyTypography.heading()),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: onRetry,
            style: ElevatedButton.styleFrom(
              backgroundColor: DairyColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

class _EmptyRouteView extends StatelessWidget {
  final VoidCallback onRefresh;

  const _EmptyRouteView({required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.check_circle_outline,
            size: 52,
            color: DairyColors.paidFg,
          ),
          const SizedBox(height: 12),
          Text('No deliveries in this shift', style: DairyTypography.heading()),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: onRefresh,
            style: OutlinedButton.styleFrom(
              foregroundColor: DairyColors.primary,
              side: const BorderSide(color: DairyColors.border),
            ),
            child: const Text('Refresh'),
          ),
        ],
      ),
    );
  }
}
