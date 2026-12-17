import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/dairy_design_tokens.dart';
import '../../data/repositories/delivery_repository.dart';

enum DeliveryEntryStatus { delivered, skipped, vacation }

class DeliveryEntryResult {
  final double deliveredQuantity;
  final double extraMilkQty;
  final DeliveryEntryStatus status;
  final String? skipReason;
  final String? deliveryNote;

  const DeliveryEntryResult({
    required this.deliveredQuantity,
    required this.extraMilkQty,
    required this.status,
    this.skipReason,
    this.deliveryNote,
  });
}

/// Bottom sheet for recording actual delivered quantity, extra milk,
/// Delivered / Skipped / Vacation status, skipped reason, and delivery notes.
class DeliveryEntrySheet extends StatefulWidget {
  final DeliveryModel delivery;
  final String customerName;
  final String address;
  final String milkTypeName;

  const DeliveryEntrySheet({
    super.key,
    required this.delivery,
    required this.customerName,
    required this.address,
    required this.milkTypeName,
  });

  static Future<DeliveryEntryResult?> show(
    BuildContext context, {
    required DeliveryModel delivery,
    required String customerName,
    required String address,
    required String milkTypeName,
  }) {
    return showModalBottomSheet<DeliveryEntryResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DeliveryEntrySheet(
        delivery: delivery,
        customerName: customerName,
        address: address,
        milkTypeName: milkTypeName,
      ),
    );
  }

  @override
  State<DeliveryEntrySheet> createState() => _DeliveryEntrySheetState();
}

class _DeliveryEntrySheetState extends State<DeliveryEntrySheet> {
  late DeliveryEntryStatus _status;
  late double _actualQty;
  late double _extraQty;
  late TextEditingController _noteController;
  String _skipReason = 'Door Locked';

  static const List<String> _skipReasons = [
    'Door Locked',
    'Customer Out',
    'No Container',
    'Quality / Other',
  ];

  @override
  void initState() {
    super.initState();
    final d = widget.delivery;
    _status = d.isOnVacation
        ? DeliveryEntryStatus.vacation
        : d.isSkipped
            ? DeliveryEntryStatus.skipped
            : DeliveryEntryStatus.delivered;
    _actualQty = d.deliveredQuantity ?? d.quantity;
    _extraQty = d.extraMilkQty;
    _skipReason = d.skipReason ?? 'Door Locked';
    _noteController = TextEditingController(text: d.deliveryNote ?? '');
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  bool get _isPartial =>
      _status == DeliveryEntryStatus.delivered &&
      _actualQty < widget.delivery.quantity;

  @override
  Widget build(BuildContext context) {
    final scheduled = widget.delivery.quantity;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: DairyColors.sheetBackground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            DairySpacing.lg,
            DairySpacing.sm,
            DairySpacing.lg,
            bottomInset + DairySpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(top: 4, bottom: 14),
                  decoration: BoxDecoration(
                    color: DairyColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                'Record Delivery',
                style: DairyTypography.heading(fontSize: 19),
              ),
              const SizedBox(height: 4),
              Text(
                '${widget.customerName} · ${widget.milkTypeName}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DairyTypography.body(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: DairyColors.primaryMedium,
                ),
              ),
              if (widget.address.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  widget.address,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DairyTypography.body(
                    fontSize: 12,
                    color: DairyColors.textMuted,
                  ),
                ),
              ],
              const SizedBox(height: DairySpacing.md),

              // Scheduled Summary Bar
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: DairyColors.surfaceSolid,
                  borderRadius:
                      BorderRadius.circular(DairySpacing.controlRadius),
                  border: Border.all(color: DairyColors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Scheduled Quantity',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: DairyTypography.body(
                          color: DairyColors.textMuted,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${scheduled.toStringAsFixed(1)} L',
                      style: DairyTypography.money(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: DairySpacing.md),

              // Status Selector
              Text(
                'Delivery Status',
                style: DairyTypography.body(
                  color: DairyColors.textMuted,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: DairySpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: _StatusChoiceChip(
                      label: 'Delivered',
                      selected: _status == DeliveryEntryStatus.delivered,
                      selectedColor: DairyColors.paidFg,
                      onTap: () => setState(
                        () => _status = DeliveryEntryStatus.delivered,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatusChoiceChip(
                      label: 'Skipped',
                      selected: _status == DeliveryEntryStatus.skipped,
                      selectedColor: DairyColors.pendingFg,
                      onTap: () => setState(
                        () => _status = DeliveryEntryStatus.skipped,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatusChoiceChip(
                      label: 'Vacation',
                      selected: _status == DeliveryEntryStatus.vacation,
                      selectedColor: DairyColors.primaryMedium,
                      onTap: () => setState(
                        () => _status = DeliveryEntryStatus.vacation,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: DairySpacing.md),

              if (_status == DeliveryEntryStatus.delivered) ...[
                _QtyStepperRow(
                  label: 'Actual Delivered',
                  value: _actualQty,
                  badgeText: _isPartial ? 'Partial' : null,
                  onDecrement: () => setState(
                    () => _actualQty = (_actualQty - 0.5).clamp(0.0, 20.0),
                  ),
                  onIncrement: () => setState(
                    () => _actualQty = (_actualQty + 0.5).clamp(0.0, 20.0),
                  ),
                ),
                const SizedBox(height: DairySpacing.sm),
                _QtyStepperRow(
                  label: 'Extra Milk',
                  value: _extraQty,
                  onDecrement: () => setState(
                    () => _extraQty = (_extraQty - 0.5).clamp(0.0, 10.0),
                  ),
                  onIncrement: () => setState(
                    () => _extraQty = (_extraQty + 0.5).clamp(0.0, 10.0),
                  ),
                ),
                const SizedBox(height: DairySpacing.md),
              ],

              if (_status == DeliveryEntryStatus.skipped) ...[
                Text(
                  'Skipped Reason',
                  style: DairyTypography.body(
                    color: DairyColors.textMuted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: DairySpacing.sm),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _skipReasons.map((reason) {
                    final selected = _skipReason == reason;
                    return ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: DairySpacing.minTouchTarget,
                      ),
                      child: Material(
                        color: selected
                            ? DairyColors.pendingBg
                            : DairyColors.surfaceSolid,
                        borderRadius:
                            BorderRadius.circular(DairySpacing.controlRadius),
                        child: InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _skipReason = reason);
                          },
                          borderRadius:
                              BorderRadius.circular(DairySpacing.controlRadius),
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
                                color: selected
                                    ? DairyColors.pendingFg
                                    : DairyColors.border,
                              ),
                            ),
                            child: Text(
                              reason,
                              style: DairyTypography.body(
                                color: selected
                                    ? DairyColors.pendingFg
                                    : DairyColors.primaryMedium,
                                fontSize: 12.5,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: DairySpacing.md),
              ],

              // Delivery Notes
              TextField(
                controller: _noteController,
                maxLines: 2,
                style: DairyTypography.body(fontSize: 13.5),
                decoration: InputDecoration(
                  labelText: 'Delivery Notes (optional)',
                  hintText: 'e.g. Left near gate, requested half liter',
                  labelStyle: DairyTypography.body(
                    color: DairyColors.textMuted,
                    fontSize: 12.5,
                  ),
                  filled: true,
                  fillColor: DairyColors.surfaceSolid,
                  border: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(DairySpacing.controlRadius),
                    borderSide: const BorderSide(color: DairyColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius:
                        BorderRadius.circular(DairySpacing.controlRadius),
                    borderSide: const BorderSide(color: DairyColors.border),
                  ),
                ),
              ),
              const SizedBox(height: DairySpacing.lg),

              // Cancel & Confirm Actions
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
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
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Cancel',
                          maxLines: 1,
                          style: DairyTypography.body(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: DairySpacing.md),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        Navigator.pop(
                          context,
                          DeliveryEntryResult(
                            deliveredQuantity:
                                _status == DeliveryEntryStatus.delivered
                                    ? _actualQty
                                    : 0.0,
                            extraMilkQty:
                                _status == DeliveryEntryStatus.delivered
                                    ? _extraQty
                                    : 0.0,
                            status: _status,
                            skipReason: _status == DeliveryEntryStatus.skipped
                                ? _skipReason
                                : null,
                            deliveryNote: _noteController.text.trim().isEmpty
                                ? null
                                : _noteController.text.trim(),
                          ),
                        );
                      },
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
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Confirm Delivery',
                          maxLines: 1,
                          style: DairyTypography.body(
                            color: Colors.white,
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
      ),
    );
  }
}

class _StatusChoiceChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color selectedColor;
  final VoidCallback onTap;

  const _StatusChoiceChip({
    required this.label,
    required this.selected,
    required this.selectedColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: DairySpacing.minTouchTarget),
      child: Material(
        color: selected ? selectedColor : DairyColors.surfaceSolid,
        borderRadius: BorderRadius.circular(DairySpacing.controlRadius),
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          borderRadius: BorderRadius.circular(DairySpacing.controlRadius),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(DairySpacing.controlRadius),
              border: Border.all(
                color: selected ? selectedColor : DairyColors.border,
              ),
            ),
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: DairyTypography.body(
                  color: selected ? Colors.white : DairyColors.primaryMedium,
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

class _QtyStepperRow extends StatelessWidget {
  final String label;
  final double value;
  final String? badgeText;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  const _QtyStepperRow({
    required this.label,
    required this.value,
    this.badgeText,
    required this.onDecrement,
    required this.onIncrement,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: DairyColors.surfaceSolid,
        borderRadius: BorderRadius.circular(DairySpacing.controlRadius),
        border: Border.all(color: DairyColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  label,
                  style: DairyTypography.body(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (badgeText != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: DairyColors.partialBg,
                      borderRadius:
                          BorderRadius.circular(DairySpacing.pillRadius),
                    ),
                    child: Text(
                      badgeText!,
                      style: DairyTypography.body(
                        color: DairyColors.partialFg,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          _StepperButton(
            icon: Icons.remove_rounded,
            tooltip: 'Decrease $label',
            onTap: onDecrement,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              '${value.toStringAsFixed(1)} L',
              style: DairyTypography.money(
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          _StepperButton(
            icon: Icons.add_rounded,
            tooltip: 'Increase $label',
            onTap: onIncrement,
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _StepperButton({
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
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: DairySpacing.minTouchTarget,
          height: DairySpacing.minTouchTarget,
          decoration: BoxDecoration(
            color: DairyColors.surfaceMuted,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: DairyColors.border),
          ),
          child: Icon(icon, color: DairyColors.primary, size: 20),
        ),
      ),
    );
  }
}

// ── Offline & Synchronization UI ──────────────────────────────────────────────

enum SyncUiState { synced, pending, offline, syncing, failed }

class SyncPillBadge extends StatelessWidget {
  final SyncUiState state;
  final int pendingCount;
  final VoidCallback onTap;

  const SyncPillBadge({
    super.key,
    required this.state,
    required this.pendingCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final (label, icon, bg, fg) = switch (state) {
      SyncUiState.synced => (
          'Synced',
          Icons.cloud_done_outlined,
          DairyColors.paidBg,
          DairyColors.paidFg,
        ),
      SyncUiState.pending => (
          'Pending ($pendingCount)',
          Icons.cloud_upload_outlined,
          DairyColors.pendingBg,
          DairyColors.pendingFg,
        ),
      SyncUiState.offline => (
          'Offline',
          Icons.cloud_off_rounded,
          DairyColors.surfaceMuted,
          DairyColors.primaryMedium,
        ),
      SyncUiState.syncing => (
          'Syncing...',
          Icons.sync_rounded,
          DairyColors.partialBg,
          DairyColors.partialFg,
        ),
      SyncUiState.failed => (
          'Sync Failed',
          Icons.error_outline_rounded,
          DairyColors.errorBg,
          DairyColors.errorFg,
        ),
    };

    return Semantics(
      button: true,
      label: 'Synchronization status: $label',
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(DairySpacing.pillRadius),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 36),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(DairySpacing.pillRadius),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 13, color: fg),
                const SizedBox(width: 4),
                Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: DairyTypography.body(
                    color: fg,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SyncStatusSheet extends StatelessWidget {
  final SyncUiState state;
  final int pendingCount;
  final DateTime lastSyncedAt;
  final VoidCallback onRetrySync;
  final ValueChanged<SyncUiState> onPreviewStateChanged;

  const SyncStatusSheet({
    super.key,
    required this.state,
    required this.pendingCount,
    required this.lastSyncedAt,
    required this.onRetrySync,
    required this.onPreviewStateChanged,
  });

  static Future<void> show(
    BuildContext context, {
    required SyncUiState state,
    required int pendingCount,
    required DateTime lastSyncedAt,
    required VoidCallback onRetrySync,
    required ValueChanged<SyncUiState> onPreviewStateChanged,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SyncStatusSheet(
        state: state,
        pendingCount: pendingCount,
        lastSyncedAt: lastSyncedAt,
        onRetrySync: onRetrySync,
        onPreviewStateChanged: onPreviewStateChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isOnline = state != SyncUiState.offline;
    final timeStr = DateFormat('hh:mm a').format(lastSyncedAt);

    return Container(
      decoration: const BoxDecoration(
        color: DairyColors.sheetBackground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            DairySpacing.lg,
            DairySpacing.sm,
            DairySpacing.lg,
            DairySpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(top: 4, bottom: 14),
                  decoration: BoxDecoration(
                    color: DairyColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                'Offline & Sync Status',
                style: DairyTypography.heading(fontSize: 19),
              ),
              const SizedBox(height: 4),
              Text(
                isOnline
                    ? 'Connected · Ready to synchronize deliveries'
                    : 'Offline Mode · Deliveries saved locally',
                style: DairyTypography.body(
                  color: DairyColors.textMuted,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: DairySpacing.md),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: DairyColors.surfaceSolid,
                  borderRadius:
                      BorderRadius.circular(DairySpacing.controlRadius),
                  border: Border.all(color: DairyColors.border),
                ),
                child: Column(
                  children: [
                    _SyncDetailRow(
                      label: 'Connection',
                      value: isOnline ? 'Online' : 'Offline',
                      valueColor: isOnline
                          ? DairyColors.paidFg
                          : DairyColors.pendingFg,
                    ),
                    const Divider(height: 16, color: DairyColors.borderSubtle),
                    _SyncDetailRow(
                      label: 'Pending Records',
                      value: '$pendingCount',
                    ),
                    const Divider(height: 16, color: DairyColors.borderSubtle),
                    _SyncDetailRow(
                      label: 'Last Synchronized',
                      value: timeStr,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: DairySpacing.md),
              Text(
                'Preview Sync State (UI Mock)',
                style: DairyTypography.body(
                  color: DairyColors.textMuted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: SyncUiState.values.map((s) {
                  final selected = s == state;
                  return ChoiceChip(
                    label: Text(s.name.toUpperCase()),
                    selected: selected,
                    onSelected: (_) {
                      onPreviewStateChanged(s);
                      Navigator.pop(context);
                    },
                    selectedColor: DairyColors.primaryMedium,
                    labelStyle: DairyTypography.body(
                      color: selected ? Colors.white : DairyColors.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: DairySpacing.md),
              ElevatedButton.icon(
                onPressed: () {
                  HapticFeedback.lightImpact();
                  onRetrySync();
                  Navigator.pop(context);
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
                icon: const Icon(Icons.sync_rounded, size: 18),
                label: Text(
                  'Retry Synchronization',
                  style: DairyTypography.body(
                    color: Colors.white,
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
}

class _SyncDetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _SyncDetailRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: DairyTypography.body(
            color: DairyColors.textMuted,
            fontSize: 13,
          ),
        ),
        Text(
          value,
          style: DairyTypography.money(
            color: valueColor ?? DairyColors.primary,
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

// ── Route Completion Summary Card ─────────────────────────────────────────────

class RouteCompletionCard extends StatelessWidget {
  final int totalStops;
  final int deliveredStops;
  final int skippedStops;
  final int vacationStops;
  final int remainingStops;
  final double totalMilkDelivered;
  final int pendingSyncCount;
  final VoidCallback onReturnToDashboard;
  final VoidCallback onViewHistory;

  const RouteCompletionCard({
    super.key,
    required this.totalStops,
    required this.deliveredStops,
    required this.skippedStops,
    required this.vacationStops,
    required this.remainingStops,
    required this.totalMilkDelivered,
    required this.pendingSyncCount,
    required this.onReturnToDashboard,
    required this.onViewHistory,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(DairySpacing.screenMargin),
      decoration: BoxDecoration(
        gradient: DairyColors.primaryRadialGradient,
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: DairyColors.paidBg,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.verified_rounded,
                  color: DairyColors.paidFg,
                  size: 20,
                ),
              ),
              const SizedBox(width: DairySpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Route Completed!',
                      style: DairyTypography.heading(
                        color: Colors.white,
                        fontSize: 18,
                      ),
                    ),
                    Text(
                      'All $totalStops scheduled stops have been processed.',
                      style: DairyTypography.body(
                        color: Colors.white.withValues(alpha: 0.78),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: DairySpacing.md),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _CompletionChip(label: 'Total', value: '$totalStops'),
              _CompletionChip(label: 'Delivered', value: '$deliveredStops'),
              _CompletionChip(label: 'Skipped', value: '$skippedStops'),
              _CompletionChip(label: 'Vacation', value: '$vacationStops'),
              _CompletionChip(label: 'Remaining', value: '$remainingStops'),
              _CompletionChip(
                label: 'Milk',
                value: '${totalMilkDelivered.toStringAsFixed(1)} L',
              ),
              _CompletionChip(
                label: 'Pending Sync',
                value: '$pendingSyncCount',
              ),
            ],
          ),
          const SizedBox(height: DairySpacing.md),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onViewHistory,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, DairySpacing.minTouchTarget),
                    foregroundColor: DairyColors.goldAccent,
                    side: BorderSide(
                      color: DairyColors.goldAccent.withValues(alpha: 0.6),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(DairySpacing.controlRadius),
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'View History',
                      style: DairyTypography.body(
                        color: DairyColors.goldAccent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: DairySpacing.sm),
              Expanded(
                child: ElevatedButton(
                  onPressed: onReturnToDashboard,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, DairySpacing.minTouchTarget),
                    backgroundColor: DairyColors.goldAccent,
                    foregroundColor: DairyColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(DairySpacing.controlRadius),
                    ),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Dashboard',
                      style: DairyTypography.body(
                        color: DairyColors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompletionChip extends StatelessWidget {
  final String label;
  final String value;

  const _CompletionChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(DairySpacing.pillRadius),
      ),
      child: Text(
        '$label: $value',
        style: DairyTypography.money(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
