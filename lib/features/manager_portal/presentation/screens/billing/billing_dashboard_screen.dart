import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../../core/theme/dairy_design_tokens.dart';
import '../../../../../core/widgets/gradient_background.dart';
import '../../../data/repositories/billing_repository.dart';
import '../../providers/billing_provider.dart';
import '../../widgets/billing_widgets.dart';

class BillingDashboardScreen extends ConsumerStatefulWidget {
  const BillingDashboardScreen({super.key});

  @override
  ConsumerState<BillingDashboardScreen> createState() =>
      _BillingDashboardScreenState();
}

class _BillingDashboardScreenState
    extends ConsumerState<BillingDashboardScreen> {
  late DateTime _selectedMonth;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  BillingFilter _filter = BillingFilter.all;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonth = DateTime(now.year, now.month);
    Future.microtask(
      () => ref.read(billingNotifierProvider.notifier).loadBills(),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _shiftMonth(int delta) {
    setState(() {
      _selectedMonth = DateTime(
        _selectedMonth.year,
        _selectedMonth.month + delta,
      );
    });
  }

  bool _isFullyPaid(BillModel bill) => bill.isPaid || bill.amountDue <= 0;

  @override
  Widget build(BuildContext context) {
    final billsState = ref.watch(billingNotifierProvider);

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GradientBackground(
        textureOpacity: 0.04,
        child: SafeArea(
          child: Column(
            children: [
              BillingHeader(
                onBack: () => context.canPop()
                    ? context.pop()
                    : context.go('/dashboard'),
                onGenerate: () => _confirmGenerate(context),
              ),
              Expanded(
                child: billsState.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(
                      color: DairyColors.primary,
                    ),
                  ),
                  error: (e, _) => _ErrorState(
                    onRetry: () => ref
                        .read(billingNotifierProvider.notifier)
                        .loadBills(),
                  ),
                  data: (allBills) {
                    final monthBills = allBills
                        .where(
                          (b) =>
                              b.billingMonth == _selectedMonth.month &&
                              b.billingYear == _selectedMonth.year,
                        )
                        .toList();

                    double totalBilled = 0;
                    double totalCollected = 0;
                    double totalPending = 0;
                    int pendingCount = 0;
                    int paidCount = 0;

                    for (final b in monthBills) {
                      totalBilled += b.totalAmount;
                      totalCollected += b.amountPaid;
                      if (_isFullyPaid(b)) {
                        paidCount++;
                      } else {
                        pendingCount++;
                        totalPending += b.amountDue;
                      }
                    }

                    final query = _searchQuery.trim().toLowerCase();
                    final filteredBills = monthBills.where((b) {
                      final matchesSearch = query.isEmpty ||
                          b.customerName.toLowerCase().contains(query);
                      if (!matchesSearch) return false;
                      return switch (_filter) {
                        BillingFilter.all => true,
                        BillingFilter.pending => !_isFullyPaid(b),
                        BillingFilter.paid => _isFullyPaid(b),
                      };
                    }).toList();

                    return RefreshIndicator(
                      color: DairyColors.primary,
                      backgroundColor: DairyColors.surfaceSolid,
                      onRefresh: () async => ref
                          .read(billingNotifierProvider.notifier)
                          .loadBills(),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final isTablet = constraints.maxWidth >=
                              DairySpacing.tabletBreakpoint;
                          final rowCount = isTablet
                              ? (filteredBills.length / 2).ceil()
                              : filteredBills.length;

                          return CustomScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            slivers: [
                              SliverPadding(
                                padding: const EdgeInsets.fromLTRB(
                                  DairySpacing.screenMargin,
                                  DairySpacing.md,
                                  DairySpacing.screenMargin,
                                  DairySpacing.md,
                                ),
                                sliver: SliverToBoxAdapter(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      BillingSummaryDashboard(
                                        totalPending: totalPending,
                                        totalBilled: totalBilled,
                                        totalCollected: totalCollected,
                                      ),
                                      const SizedBox(height: DairySpacing.md),
                                      BillingControlsBar(
                                        selectedMonth: _selectedMonth,
                                        onPreviousMonth: () => _shiftMonth(-1),
                                        onNextMonth: () => _shiftMonth(1),
                                        searchController: _searchController,
                                        searchQuery: _searchQuery,
                                        onSearchChanged: (val) =>
                                            setState(() => _searchQuery = val),
                                        selectedFilter: _filter,
                                        onFilterChanged: (f) =>
                                            setState(() => _filter = f),
                                        allCount: monthBills.length,
                                        pendingCount: pendingCount,
                                        paidCount: paidCount,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (filteredBills.isEmpty)
                                SliverFillRemaining(
                                  hasScrollBody: false,
                                  child: _EmptyBillsState(
                                    hasAnyBillsInMonth: monthBills.isNotEmpty,
                                    selectedMonth: _selectedMonth,
                                    onGenerate: () => _confirmGenerate(context),
                                    onClearFilters: () {
                                      _searchController.clear();
                                      setState(() {
                                        _searchQuery = '';
                                        _filter = BillingFilter.all;
                                      });
                                    },
                                  ),
                                )
                              else
                                SliverPadding(
                                  padding: const EdgeInsets.fromLTRB(
                                    DairySpacing.screenMargin,
                                    0,
                                    DairySpacing.screenMargin,
                                    DairySpacing.xl,
                                  ),
                                  sliver: SliverList.builder(
                                    itemCount: rowCount,
                                    itemBuilder: (context, index) {
                                      if (!isTablet) {
                                        final bill = filteredBills[index];
                                        return Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: DairySpacing.cardGap,
                                          ),
                                          child: CustomerBillCard(
                                            bill: bill,
                                            onCollectPayment: () =>
                                                _showPaymentSheet(
                                              context,
                                              bill,
                                            ),
                                          ),
                                        );
                                      }

                                      final firstIndex = index * 2;
                                      final secondIndex = firstIndex + 1;
                                      final firstBill =
                                          filteredBills[firstIndex];
                                      final secondBill =
                                          secondIndex < filteredBills.length
                                              ? filteredBills[secondIndex]
                                              : null;

                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: DairySpacing.cardGap,
                                        ),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Expanded(
                                              child: CustomerBillCard(
                                                bill: firstBill,
                                                onCollectPayment: () =>
                                                    _showPaymentSheet(
                                                  context,
                                                  firstBill,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(
                                              width: DairySpacing.cardGap,
                                            ),
                                            Expanded(
                                              child: secondBill != null
                                                  ? CustomerBillCard(
                                                      bill: secondBill,
                                                      onCollectPayment: () =>
                                                          _showPaymentSheet(
                                                        context,
                                                        secondBill,
                                                      ),
                                                    )
                                                  : const SizedBox.shrink(),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                ),
                            ],
                          );
                        },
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

  Future<void> _confirmGenerate(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: DairyColors.sheetBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DairySpacing.cardRadius),
        ),
        child: Padding(
          padding: const EdgeInsets.all(DairySpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Generate Bills?',
                style: DairyTypography.heading(fontSize: 19),
              ),
              const SizedBox(height: DairySpacing.sm),
              Text(
                'This will generate bills for all active customers this month. Already-generated bills will not be duplicated.',
                style: DairyTypography.body(
                  color: DairyColors.textMuted,
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(height: DairySpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, DairySpacing.minTouchTarget),
                        foregroundColor: DairyColors.primaryMedium,
                        side: const BorderSide(color: DairyColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            DairySpacing.controlRadius,
                          ),
                        ),
                      ),
                      child: Text(
                        'Cancel',
                        style: DairyTypography.body(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: DairySpacing.md),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, DairySpacing.minTouchTarget),
                        backgroundColor: DairyColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            DairySpacing.controlRadius,
                          ),
                        ),
                      ),
                      child: Text(
                        'Generate',
                        style: DairyTypography.body(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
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
    if (confirm == true) {
      await ref.read(billingNotifierProvider.notifier).generateBills();
      ref.invalidate(totalPendingAmountProvider);
    }
  }

  void _showPaymentSheet(BuildContext context, BillModel bill) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PaymentSheet(
        bill: bill,
        onRecord: (method) async {
          await ref.read(billingNotifierProvider.notifier).recordPayment(
                billId: bill.id,
                amount: bill.amountDue,
                method: method,
              );
          ref.invalidate(totalPendingAmountProvider);
        },
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final VoidCallback onRetry;

  const _ErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(DairySpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: const BoxDecoration(
                color: DairyColors.errorBg,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline,
                size: 32,
                color: DairyColors.errorFg,
              ),
            ),
            const SizedBox(height: DairySpacing.md),
            Text(
              'Could not load bills',
              style: DairyTypography.heading(fontSize: 17),
            ),
            const SizedBox(height: DairySpacing.md),
            OutlinedButton(
              onPressed: () {
                HapticFeedback.lightImpact();
                onRetry();
              },
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(120, DairySpacing.minTouchTarget),
                foregroundColor: DairyColors.primary,
                side: const BorderSide(color: DairyColors.primary),
                shape: RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(DairySpacing.controlRadius),
                ),
              ),
              child: Text(
                'Retry',
                style: DairyTypography.body(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyBillsState extends StatelessWidget {
  final bool hasAnyBillsInMonth;
  final DateTime selectedMonth;
  final VoidCallback onGenerate;
  final VoidCallback onClearFilters;

  const _EmptyBillsState({
    required this.hasAnyBillsInMonth,
    required this.selectedMonth,
    required this.onGenerate,
    required this.onClearFilters,
  });

  @override
  Widget build(BuildContext context) {
    final monthText = DateFormat('MMMM yyyy').format(selectedMonth);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(DairySpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              hasAnyBillsInMonth
                  ? 'No matching bills'
                  : 'No bills for $monthText',
              textAlign: TextAlign.center,
              style: DairyTypography.heading(fontSize: 17),
            ),
            const SizedBox(height: 6),
            Text(
              hasAnyBillsInMonth
                  ? 'Try clearing your search or changing the status filter.'
                  : 'Tap Generate to create bills for all active customers.',
              textAlign: TextAlign.center,
              style: DairyTypography.body(
                color: DairyColors.textMuted,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: DairySpacing.md),
            ElevatedButton(
              onPressed: () {
                HapticFeedback.lightImpact();
                if (hasAnyBillsInMonth) {
                  onClearFilters();
                } else {
                  onGenerate();
                }
              },
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(140, DairySpacing.minTouchTarget),
                backgroundColor: DairyColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(DairySpacing.controlRadius),
                ),
              ),
              child: Text(
                hasAnyBillsInMonth ? 'Reset Filters' : 'Generate Bills',
                style: DairyTypography.body(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentSheet extends StatefulWidget {
  final BillModel bill;
  final Future<void> Function(String method) onRecord;

  const _PaymentSheet({required this.bill, required this.onRecord});

  @override
  State<_PaymentSheet> createState() => _PaymentSheetState();
}

class _PaymentSheetState extends State<_PaymentSheet> {
  String _method = 'cash';

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat('#,##0', 'en_IN');

    return Container(
      decoration: const BoxDecoration(
        color: DairyColors.sheetBackground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
            left: DairySpacing.lg,
            right: DairySpacing.lg,
            top: 8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(top: 6, bottom: 16),
                  decoration: BoxDecoration(
                    color: DairyColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                'Collect Payment',
                style: DairyTypography.heading(fontSize: 19),
              ),
              const SizedBox(height: 4),
              Text(
                widget.bill.customerName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DairyTypography.body(
                  color: DairyColors.textMuted,
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: DairyColors.surfaceSolid,
                  borderRadius: BorderRadius.circular(DairySpacing.controlRadius),
                  border: Border.all(color: DairyColors.border, width: 1),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Outstanding Balance',
                      style: DairyTypography.body(
                        color: DairyColors.primaryMedium,
                        fontSize: 13.5,
                      ),
                    ),
                    Text(
                      'â‚¹${currency.format(widget.bill.amountDue)}',
                      style: DairyTypography.money(
                        color: DairyColors.primary,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Payment Mode',
                style: DairyTypography.body(
                  color: DairyColors.textMuted,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _modeChip('cash', 'Cash'),
                  _modeChip('upi', 'UPI Transfer'),
                  _modeChip('bank_transfer', 'Bank Transfer'),
                ],
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () async {
                  HapticFeedback.lightImpact();
                  await widget.onRecord(_method);
                  if (context.mounted) {
                    Navigator.pop(context);
                  }
                },
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                  backgroundColor: DairyColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(DairySpacing.controlRadius),
                  ),
                ),
                child: Text(
                  'Record â‚¹${currency.format(widget.bill.amountDue)} Collected',
                  style: DairyTypography.money(
                    color: Colors.white,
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
  }

  Widget _modeChip(String id, String label) {
    final isSelected = _method == id;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: DairySpacing.minTouchTarget),
      child: Material(
        color: isSelected ? DairyColors.primary : DairyColors.surfaceSolid,
        borderRadius: BorderRadius.circular(DairySpacing.controlRadius),
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _method = id);
          },
          borderRadius: BorderRadius.circular(DairySpacing.controlRadius),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(DairySpacing.controlRadius),
              border: Border.all(
                color: isSelected ? DairyColors.primary : DairyColors.border,
                width: 1,
              ),
            ),
            child: Text(
              label,
              style: DairyTypography.body(
                color: isSelected ? Colors.white : DairyColors.primaryMedium,
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
