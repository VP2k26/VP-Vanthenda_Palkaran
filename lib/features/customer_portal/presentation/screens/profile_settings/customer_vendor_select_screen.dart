import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../../core/routing/app_routes.dart';
import '../../../../../core/widgets/customer_scaffold.dart';
import '../../providers/customer_vendor_provider.dart';

class CustomerVendorSelectScreen extends ConsumerStatefulWidget {
  final bool isSwitching;

  const CustomerVendorSelectScreen({
    super.key,
    this.isSwitching = false,
  });

  @override
  ConsumerState<CustomerVendorSelectScreen> createState() =>
      _CustomerVendorSelectScreenState();
}

class _CustomerVendorSelectScreenState
    extends ConsumerState<CustomerVendorSelectScreen> {
  static const Color _bg = Color(0xFFFAF6EE);
  static const Color _surface = Color(0xEAFFFBEA);
  static const Color _darkBrown = Color(0xFF3D2314);
  static const Color _mediumBrown = Color(0xFF5A3E2B);
  static const Color _subText = Color(0xFF6E5647);
  static const Color _border = Color(0xFFE8DFC8);
  static const Color _goldAccent = Color(0xFFFFF3AB);

  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _codeCtrl = TextEditingController();
  String _searchQuery = '';
  String? _codeError;

  @override
  void dispose() {
    _searchCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  void _applyVendorCode(List<DairyVendorOption> vendors) {
    HapticFeedback.lightImpact();
    final raw = _codeCtrl.text.trim().toLowerCase();
    if (raw.isEmpty) {
      setState(() => _codeError = 'Enter a dairy code or vendor phone');
      return;
    }

    final cleanDigits = raw.replaceAll(RegExp(r'\D'), '');
    DairyVendorOption? matched;
    for (final v in vendors) {
      final phoneDigits = v.phone.replaceAll(RegExp(r'\D'), '');
      if (v.code.toLowerCase() == raw ||
          (cleanDigits.length >= 6 && phoneDigits.endsWith(cleanDigits))) {
        matched = v;
        break;
      }
    }

    if (matched == null) {
      setState(
        () => _codeError = 'No dairy found for "$raw" (try SKD-101 or AFF-204)',
      );
      return;
    }

    setState(() => _codeError = null);
    FocusScope.of(context).unfocus();
    _openSubscriptionConfirmSheet(matched, joinedViaCode: true);
  }

  void _openSubscriptionConfirmSheet(
    DairyVendorOption vendor, {
    bool joinedViaCode = false,
  }) {
    HapticFeedback.mediumImpact();
    final currentSub = ref.read(customerSubscriptionProvider);
    final isSameVendor =
        widget.isSwitching && currentSub.vendor.id == vendor.id;

    String selectedVariety = currentSub.milkVariety;
    double morningQty =
        currentSub.morningQty > 0 ? currentSub.morningQty : 1.0;
    double eveningQty = currentSub.eveningQty;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final rate = selectedVariety.contains('Buffalo')
              ? vendor.buffaloRate
              : vendor.cowRate;
          final dailyTotal = (morningQty + eveningQty) * rate;

          return SafeArea(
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
                        width: 44,
                        height: 4.5,
                        decoration: BoxDecoration(
                          color: _darkBrown.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Header
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: _goldAccent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.storefront_rounded,
                            color: _darkBrown,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                vendor.dairyName,
                                style: GoogleFonts.fraunces(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: _darkBrown,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                '${vendor.ownerName} â€¢ ${vendor.area}',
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
                    const SizedBox(height: 14),

                    // Switch Vendor Safeguard Notice
                    if (widget.isSwitching && !isSameVendor) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _bg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _border),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.info_outline_rounded,
                              size: 18,
                              color: _darkBrown,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                currentSub.pendingDues > 0
                                    ? 'Your past bills & 30-day milk card with ${currentSub.vendor.dairyName} will remain saved (â‚¹${currentSub.pendingDues.toStringAsFixed(0)} due).'
                                    : 'Your past bills & milk card history with ${currentSub.vendor.dairyName} will be preserved cleanly.',
                                style: GoogleFonts.outfit(
                                  fontSize: 11.5,
                                  color: _mediumBrown,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],

                    // Variety Picker
                    Text(
                      'CHOOSE MILK VARIETY',
                      style: GoogleFonts.outfit(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                        color: _subText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: _buildSheetChip(
                            label:
                                'Cow Milk (â‚¹${vendor.cowRate.toStringAsFixed(0)}/L)',
                            isSelected: selectedVariety == 'Cow Milk',
                            onTap: () => setSheetState(
                              () => selectedVariety = 'Cow Milk',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildSheetChip(
                            label:
                                'Buffalo Milk (â‚¹${vendor.buffaloRate.toStringAsFixed(0)}/L)',
                            isSelected: selectedVariety == 'Buffalo Milk',
                            onTap: () => setSheetState(
                              () => selectedVariety = 'Buffalo Milk',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Morning & Evening Quotas
                    Text(
                      'DAILY DOORSTEP QUANTITY',
                      style: GoogleFonts.outfit(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                        color: _subText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _buildQtyStepperRow(
                      label: 'Morning Drop',
                      time: vendor.morningWindow,
                      qty: morningQty,
                      onMinus: morningQty > 0
                          ? () => setSheetState(() => morningQty -= 0.5)
                          : null,
                      onPlus: morningQty < 5.0
                          ? () => setSheetState(() => morningQty += 0.5)
                          : null,
                    ),
                    const SizedBox(height: 8),
                    _buildQtyStepperRow(
                      label: 'Evening Drop',
                      time: vendor.eveningWindow,
                      qty: eveningQty,
                      onMinus: eveningQty > 0
                          ? () => setSheetState(() => eveningQty -= 0.5)
                          : null,
                      onPlus: eveningQty < 5.0
                          ? () => setSheetState(() => eveningQty += 0.5)
                          : null,
                    ),
                    const SizedBox(height: 14),

                    // Daily Summary Strip
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: _bg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Daily Total: ${(morningQty + eveningQty).toStringAsFixed(1)} L / day',
                              style: GoogleFonts.outfit(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: _darkBrown,
                              ),
                            ),
                          ),
                          Text(
                            'â‚¹${dailyTotal.toStringAsFixed(0)}/day',
                            style: GoogleFonts.fraunces(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _darkBrown,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Confirm Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _darkBrown,
                          foregroundColor: _surface,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: (morningQty + eveningQty) <= 0
                            ? null
                            : () async {
                                HapticFeedback.mediumImpact();
                                await ref
                                    .read(customerSubscriptionProvider.notifier)
                                    .selectOrSwitchVendor(
                                      vendor: vendor,
                                      milkVariety: selectedVariety,
                                      morningQty: morningQty,
                                      eveningQty: eveningQty,
                                      isSwitching: widget.isSwitching,
                                      joinedViaCode: joinedViaCode,
                                    );
                                if (!ctx.mounted) return;
                                Navigator.pop(ctx);
                                if (!mounted) return;
                                if (widget.isSwitching && context.canPop()) {
                                  context.pop();
                                } else {
                                  context.go(AppRoutes.customerHome);
                                }
                              },
                        child: Text(
                          isSameVendor
                              ? 'Update Milk Plan'
                              : (widget.isSwitching
                                    ? 'Switch to ${vendor.dairyName}'
                                    : 'Confirm & Start Milk Drops'),
                          style: GoogleFonts.outfit(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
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

  Widget _buildSheetChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      splashColor: _darkBrown.withValues(alpha: 0.08),
      highlightColor: _darkBrown.withValues(alpha: 0.05),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? _darkBrown : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? _darkBrown : _border,
            width: isSelected ? 1.4 : 1,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: GoogleFonts.outfit(
              fontSize: 11.5,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? Colors.white : _mediumBrown,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }

  Widget _buildQtyStepperRow({
    required String label,
    required String time,
    required double qty,
    required VoidCallback? onMinus,
    required VoidCallback? onPlus,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _darkBrown,
                  ),
                ),
                Text(
                  time,
                  style: GoogleFonts.outfit(fontSize: 11, color: _subText),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                padding: EdgeInsets.zero,
                onPressed: onMinus,
                icon: const Icon(
                  Icons.remove_circle_outline_rounded,
                  color: _darkBrown,
                ),
              ),
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _border),
                ),
                child: Text(
                  '${qty.toStringAsFixed(1)} L',
                  style: GoogleFonts.fraunces(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _darkBrown,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                padding: EdgeInsets.zero,
                onPressed: onPlus,
                icon: const Icon(
                  Icons.add_circle_outline_rounded,
                  color: _darkBrown,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vendorsAsync = ref.watch(availableVendorsProvider);
    final currentSub = ref.watch(customerSubscriptionProvider);

    return CustomerScaffold(
      title: widget.isSwitching ? 'Switch Dairy Vendor' : 'Choose Dairy Vendor',
      subtitle: widget.isSwitching
          ? 'Search nearby dairies or enter a dairy code'
          : 'Pick your doorstep milk supplier to begin',
      titleIcon: Icons.storefront_rounded,
      showBackButton: widget.isSwitching,
      body: vendorsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: _darkBrown),
        ),
        error: (e, _) => Center(
          child: Text(
            'Could not load dairy vendors',
            style: GoogleFonts.outfit(color: _darkBrown),
          ),
        ),
        data: (vendors) {
          final q = _searchQuery.trim().toLowerCase();
          final filtered = q.isEmpty
              ? vendors
              : vendors.where((v) {
                  return v.dairyName.toLowerCase().contains(q) ||
                      v.ownerName.toLowerCase().contains(q) ||
                      v.area.toLowerCase().contains(q) ||
                      v.code.toLowerCase().contains(q);
                }).toList();

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // â”€â”€ 1. Quick Join by Vendor Code / Phone â”€â”€
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: _border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'HAVE A DAIRY CODE OR PHONE?',
                        style: GoogleFonts.outfit(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                          color: _subText,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _codeCtrl,
                              textCapitalization: TextCapitalization.characters,
                              style: GoogleFonts.outfit(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: _darkBrown,
                              ),
                              decoration: InputDecoration(
                                hintText: 'e.g. SKD-101 or AFF-204',
                                hintStyle: GoogleFonts.outfit(
                                  fontSize: 12.5,
                                  color: _subText,
                                ),
                                filled: true,
                                fillColor: _bg,
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 11,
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
                                  borderSide: const BorderSide(
                                    color: _darkBrown,
                                    width: 1.3,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _darkBrown,
                              foregroundColor: _surface,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () => _applyVendorCode(vendors),
                            child: Text(
                              'Apply',
                              style: GoogleFonts.outfit(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_codeError != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          _codeError!,
                          style: GoogleFonts.outfit(
                            fontSize: 11.5,
                            color: const Color(0xFFD32F2F),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // â”€â”€ 2. Live Search Bar â”€â”€
                TextField(
                  controller: _searchCtrl,
                  onChanged: (val) => setState(() => _searchQuery = val),
                  style: GoogleFonts.outfit(
                    fontSize: 13.5,
                    color: _darkBrown,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Search by dairy name, area or street...',
                    hintStyle: GoogleFonts.outfit(
                      fontSize: 13,
                      color: _subText,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: _darkBrown,
                      size: 20,
                    ),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _searchQuery = '');
                            },
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: _subText,
                            ),
                          )
                        : null,
                    filled: true,
                    fillColor: _surface,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: _border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: _border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                        color: _darkBrown,
                        width: 1.3,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                Text(
                  'AVAILABLE DAIRY VENDORS (${filtered.length})',
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                    color: _subText,
                  ),
                ),
                const SizedBox(height: 10),

                if (filtered.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: _surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: _border),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.search_off_rounded,
                          size: 32,
                          color: _subText,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'No matching dairy vendors found',
                          style: GoogleFonts.fraunces(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: _darkBrown,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Try searching another area or enter a vendor code above.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.outfit(
                            fontSize: 12,
                            color: _subText,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...filtered.map((vendor) {
                    final isCurrent =
                        widget.isSwitching && currentSub.vendor.id == vendor.id;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: InkWell(
                        onTap: () => _openSubscriptionConfirmSheet(vendor),
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: _surface,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: isCurrent ? _darkBrown : _border,
                              width: isCurrent ? 1.5 : 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: _darkBrown.withValues(alpha: 0.03),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(9),
                                    decoration: BoxDecoration(
                                      color: _goldAccent,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(
                                      Icons.storefront_rounded,
                                      color: _darkBrown,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                vendor.dairyName,
                                                style: GoogleFonts.fraunces(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w700,
                                                  color: _darkBrown,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: _bg,
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                                border:
                                                    Border.all(color: _border),
                                              ),
                                              child: Text(
                                                vendor.code,
                                                style: GoogleFonts.outfit(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w800,
                                                  color: _darkBrown,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${vendor.ownerName} â€¢ ${vendor.area}',
                                          style: GoogleFonts.outfit(
                                            fontSize: 12,
                                            color: _subText,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        _buildRateTag(
                                          'Cow â‚¹${vendor.cowRate.toStringAsFixed(0)}/L',
                                        ),
                                        _buildRateTag(
                                          'Buffalo â‚¹${vendor.buffaloRate.toStringAsFixed(0)}/L',
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isCurrent ? Colors.white : _darkBrown,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: _darkBrown),
                                    ),
                                    child: Text(
                                      isCurrent ? 'Current' : 'Select',
                                      style: GoogleFonts.outfit(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color:
                                            isCurrent ? _darkBrown : _surface,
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
                  }),
                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildRateTag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _border),
      ),
      child: Text(
        text,
        style: GoogleFonts.outfit(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: _darkBrown,
        ),
      ),
    );
  }
}

