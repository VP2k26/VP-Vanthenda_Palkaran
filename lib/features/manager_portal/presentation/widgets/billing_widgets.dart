import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/dairy_design_tokens.dart';
import '../../data/repositories/billing_repository.dart';

enum BillingFilter { all, pending, paid }

/// Compact header with 48dp back button, Billing title, short subtitle and Generate button.
class BillingHeader extends StatelessWidget {
  final VoidCallback onBack;
  final VoidCallback onGenerate;

  const BillingHeader({
    super.key,
    required this.onBack,
    required this.onGenerate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(8, 8, DairySpacing.screenMargin, 10),
      decoration: BoxDecoration(
        color: DairyColors.goldAccent.withValues(alpha: 0.48),
        border: Border(
          bottom: BorderSide(
            color: DairyColors.border.withValues(alpha: 0.9),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Back',
            child: InkWell(
              onTap: () {
                HapticFeedback.lightImpact();
                onBack();
              },
              borderRadius: BorderRadius.circular(DairySpacing.controlRadius),
              child: SizedBox(
                width: DairySpacing.minTouchTarget,
                height: DairySpacing.minTouchTarget,
                child: Center(
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: DairyColors.surfaceSolid,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: DairyColors.border, width: 1),
                    ),
                    child: const Icon(
                      Icons.arrow_back_rounded,
                      color: DairyColors.primary,
                      size: 18,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Billing',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DairyTypography.heading(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
                Text(
                  'Monthly bills & collections',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DairyTypography.body(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: DairyColors.primaryMedium,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: DairySpacing.minTouchTarget,
            ),
            child: Material(
              color: DairyColors.surfaceSolid,
              borderRadius: BorderRadius.circular(DairySpacing.controlRadius),
              child: InkWell(
                onTap: () {
                  HapticFeedback.lightImpact();
                  onGenerate();
                },
                borderRadius: BorderRadius.circular(DairySpacing.controlRadius),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(
                      DairySpacing.controlRadius,
                    ),
                    border: Border.all(
                      color: DairyColors.primary.withValues(alpha: 0.35),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.autorenew_rounded,
                        color: DairyColors.primary,
                        size: 15,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Generate',
                        maxLines: 1,
                        softWrap: false,
                        style: DairyTypography.body(
                          color: DairyColors.primary,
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
        ],
      ),
    );
  }
}

/// Compact financial summary card showing pending, billed, collected and progress.
class BillingSummaryDashboard extends StatelessWidget {
  final double totalPending;
  final double totalBilled;
  final double totalCollected;

  const BillingSummaryDashboard({
    super.key,
    required this.totalPending,
    required this.totalBilled,
    required this.totalCollected,
  });

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat('#,##0', 'en_IN');
    final progress = totalBilled > 0
        ? (totalCollected / totalBilled).clamp(0.0, 1.0)
        : 0.0;
    final percentText = '${(progress * 100).round()}% collected';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(DairySpacing.screenMargin),
      decoration: BoxDecoration(
        gradient: const RadialGradient(
          colors: [
            Color(0xFF5A371E), // Darker woody brown center
            DairyColors.primary,
            Color(0xFF28160B), // Deep espresso edge
          ],
          stops: [0.0, 0.55, 1.0],
          center: Alignment.center,
          radius: 1.15,
        ),
        borderRadius: BorderRadius.circular(DairySpacing.cardRadius),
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
          // Top row: Pending label + progress percentage pill
          Row(
            children: [
              Expanded(
                child: Text(
                  'Pending Collection',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DairyTypography.body(
                    color: Colors.white.withValues(alpha: 0.82),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: DairyColors.goldAccent.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(DairySpacing.pillRadius),
                ),
                child: Text(
                  percentText,
                  style: DairyTypography.money(
                    color: DairyColors.goldAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          // Pending amount
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '₹${currency.format(totalPending)}',
              style: DairyTypography.money(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Collection progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: Colors.white.withValues(alpha: 0.18),
              valueColor: const AlwaysStoppedAnimation<Color>(
                DairyColors.goldAccent,
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Billed & Collected breakdown
          Row(
            children: [
              Expanded(
                child: _SummaryMetric(
                  label: 'Total Billed',
                  value: '₹${currency.format(totalBilled)}',
                ),
              ),
              Container(
                width: 1,
                height: 28,
                color: Colors.white.withValues(alpha: 0.18),
                margin: const EdgeInsets.symmetric(horizontal: 12),
              ),
              Expanded(
                child: _SummaryMetric(
                  label: 'Collected',
                  value: '₹${currency.format(totalCollected)}',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: DairyTypography.body(
            color: Colors.white.withValues(alpha: 0.74),
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: DairyTypography.money(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

/// Functional month selector, search bar and All / Pending / Paid filter pills.
class BillingControlsBar extends StatelessWidget {
  final DateTime selectedMonth;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final TextEditingController searchController;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final BillingFilter selectedFilter;
  final ValueChanged<BillingFilter> onFilterChanged;
  final int allCount;
  final int pendingCount;
  final int paidCount;

  const BillingControlsBar({
    super.key,
    required this.selectedMonth,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.searchController,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.selectedFilter,
    required this.onFilterChanged,
    required this.allCount,
    required this.pendingCount,
    required this.paidCount,
  });

  @override
  Widget build(BuildContext context) {
    final monthLabel = DateFormat('MMM yyyy').format(selectedMonth);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= DairySpacing.tabletBreakpoint;

        final monthSelector = Container(
          constraints: const BoxConstraints(
            minHeight: DairySpacing.minTouchTarget,
          ),
          decoration: BoxDecoration(
            color: DairyColors.surfaceSolid,
            borderRadius: BorderRadius.circular(DairySpacing.controlRadius),
            border: Border.all(color: DairyColors.border, width: 1),
          ),
          child: Row(
            mainAxisSize: isWide ? MainAxisSize.min : MainAxisSize.max,
            children: [
              _MonthNavButton(
                icon: Icons.chevron_left_rounded,
                tooltip: 'Previous month',
                onTap: onPreviousMonth,
              ),
              Expanded(
                flex: isWide ? 0 : 1,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    monthLabel,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DairyTypography.body(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              _MonthNavButton(
                icon: Icons.chevron_right_rounded,
                tooltip: 'Next month',
                onTap: onNextMonth,
              ),
            ],
          ),
        );

        final searchField = Container(
          constraints: const BoxConstraints(
            minHeight: DairySpacing.minTouchTarget,
          ),
          decoration: BoxDecoration(
            color: DairyColors.surfaceSolid,
            borderRadius: BorderRadius.circular(DairySpacing.controlRadius),
            border: Border.all(color: DairyColors.border, width: 1),
          ),
          child: TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            style: DairyTypography.body(
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search customer...',
              hintStyle: DairyTypography.body(
                color: DairyColors.textMuted,
                fontSize: 13.5,
                fontWeight: FontWeight.w400,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: DairyColors.textMuted,
                size: 20,
              ),
              suffixIcon: searchQuery.isNotEmpty
                  ? IconButton(
                      tooltip: 'Clear search',
                      onPressed: () {
                        searchController.clear();
                        onSearchChanged('');
                      },
                      icon: const Icon(
                        Icons.close_rounded,
                        color: DairyColors.textMuted,
                        size: 18,
                      ),
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 13,
              ),
            ),
          ),
        );

        final filterRow = Row(
          children: [
            Expanded(
              child: _FilterChip(
                label: 'All',
                count: allCount,
                selected: selectedFilter == BillingFilter.all,
                onTap: () => onFilterChanged(BillingFilter.all),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _FilterChip(
                label: 'Pending',
                count: pendingCount,
                selected: selectedFilter == BillingFilter.pending,
                onTap: () => onFilterChanged(BillingFilter.pending),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _FilterChip(
                label: 'Paid',
                count: paidCount,
                selected: selectedFilter == BillingFilter.paid,
                onTap: () => onFilterChanged(BillingFilter.paid),
              ),
            ),
          ],
        );

        if (isWide) {
          return Column(
            children: [
              Row(
                children: [
                  monthSelector,
                  const SizedBox(width: 10),
                  Expanded(child: searchField),
                ],
              ),
              const SizedBox(height: 10),
              filterRow,
            ],
          );
        }

        return Column(
          children: [
            monthSelector,
            const SizedBox(height: 8),
            searchField,
            const SizedBox(height: 8),
            filterRow,
          ],
        );
      },
    );
  }
}

class _MonthNavButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _MonthNavButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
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
        child: SizedBox(
          width: DairySpacing.minTouchTarget,
          height: DairySpacing.minTouchTarget,
          child: Icon(icon, color: DairyColors.primary, size: 22),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.count,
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
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          borderRadius: BorderRadius.circular(DairySpacing.controlRadius),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(DairySpacing.controlRadius),
              border: Border.all(
                color: selected
                    ? DairyColors.primaryMedium
                    : DairyColors.border,
                width: 1,
              ),
            ),
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$label ($count)',
                maxLines: 1,
                softWrap: false,
                style: DairyTypography.money(
                  color: selected ? Colors.white : DairyColors.textMuted,
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum BillPaymentStatus { pending, partiallyPaid, fullyPaid }

/// Reusable compact customer billing card.
class CustomerBillCard extends StatelessWidget {
  final BillModel bill;
  final VoidCallback onCollectPayment;

  const CustomerBillCard({
    super.key,
    required this.bill,
    required this.onCollectPayment,
  });

  BillPaymentStatus get _status {
    if (bill.isPaid || bill.amountDue <= 0) {
      return BillPaymentStatus.fullyPaid;
    }
    if (bill.amountPaid > 0) {
      return BillPaymentStatus.partiallyPaid;
    }
    return BillPaymentStatus.pending;
  }

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat('#,##0', 'en_IN');
    final status = _status;
    final hasOutstanding = status != BillPaymentStatus.fullyPaid;

    final (statusLabel, statusBg, statusFg) = switch (status) {
      BillPaymentStatus.fullyPaid => (
        'Fully Paid',
        DairyColors.paidBg,
        DairyColors.paidFg,
      ),
      BillPaymentStatus.partiallyPaid => (
        'Partially Paid',
        DairyColors.partialBg,
        DairyColors.partialFg,
      ),
      BillPaymentStatus.pending => (
        'Pending',
        DairyColors.pendingBg,
        DairyColors.pendingFg,
      ),
    };

    return Container(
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
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header row: Customer Name + Status Pill
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  bill.customerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DairyTypography.heading(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(DairySpacing.pillRadius),
                ),
                child: Text(
                  statusLabel,
                  maxLines: 1,
                  softWrap: false,
                  style: DairyTypography.body(
                    color: statusFg,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Quantity & Total Bill row
          Wrap(
            spacing: 12,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '${bill.totalLiters.toStringAsFixed(1)} L delivered',
                style: DairyTypography.money(
                  color: DairyColors.textMuted,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                'Bill: ₹${currency.format(bill.totalAmount)}',
                style: DairyTypography.money(
                  color: DairyColors.primaryMedium,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: DairyColors.borderSubtle),
          const SizedBox(height: 10),

          // Paid, Balance & Conditional Collect Action
          LayoutBuilder(
            builder: (context, constraints) {
              final textScale = MediaQuery.textScalerOf(context).scale(1.0);
              final stackAction =
                  hasOutstanding &&
                  (constraints.maxWidth < 280 || textScale > 1.15);

              final amounts = Wrap(
                spacing: 14,
                runSpacing: 6,
                children: [
                  _AmountPair(
                    label: 'Paid',
                    amount: '₹${currency.format(bill.amountPaid)}',
                    valueColor: DairyColors.paidFg,
                  ),
                  _AmountPair(
                    label: 'Balance',
                    amount: '₹${currency.format(bill.amountDue)}',
                    valueColor: hasOutstanding
                        ? DairyColors.pendingFg
                        : DairyColors.textMuted,
                  ),
                ],
              );

              if (!hasOutstanding) {
                return amounts;
              }

              final collectButton = ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: DairySpacing.minTouchTarget,
                ),
                child: Material(
                  color: DairyColors.goldAccent.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(
                    DairySpacing.controlRadius,
                  ),
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onCollectPayment();
                    },
                    borderRadius: BorderRadius.circular(
                      DairySpacing.controlRadius,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(
                          DairySpacing.controlRadius,
                        ),
                        border: Border.all(
                          color: DairyColors.primary.withValues(alpha: 0.45),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        'Collect Payment',
                        maxLines: 1,
                        softWrap: false,
                        textAlign: TextAlign.center,
                        style: DairyTypography.body(
                          color: DairyColors.primary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              );

              if (stackAction) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    amounts,
                    const SizedBox(height: 10),
                    collectButton,
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(child: amounts),
                  const SizedBox(width: 10),
                  collectButton,
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _AmountPair extends StatelessWidget {
  final String label;
  final String amount;
  final Color valueColor;

  const _AmountPair({
    required this.label,
    required this.amount,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: DairyTypography.body(
            color: DairyColors.textMuted,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 1),
        Text(
          amount,
          style: DairyTypography.money(
            color: valueColor,
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
