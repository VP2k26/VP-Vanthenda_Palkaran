import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../../../../core/database/supabase_service.dart';
import '../../../../../core/widgets/customer_scaffold.dart';

part 'customer_bills_screen.g.dart';

// â”€â”€â”€ Model â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class CustomerBill {
  final String id;
  final int billingMonth;
  final int billingYear;
  final double totalLiters;
  final double totalAmount;
  final double amountPaid;
  final double amountDue;
  final bool isPaid;

  const CustomerBill({
    required this.id,
    required this.billingMonth,
    required this.billingYear,
    required this.totalLiters,
    required this.totalAmount,
    required this.amountPaid,
    required this.amountDue,
    required this.isPaid,
  });

  factory CustomerBill.fromJson(Map<String, dynamic> json) => CustomerBill(
        id: json['id'] as String,
        billingMonth: json['billing_month'] as int,
        billingYear: json['billing_year'] as int,
        totalLiters: (json['total_liters'] as num?)?.toDouble() ?? 0,
        totalAmount: (json['total_amount'] as num?)?.toDouble() ?? 0,
        amountPaid: (json['amount_paid'] as num?)?.toDouble() ?? 0,
        amountDue: (json['amount_due'] as num?)?.toDouble() ?? 0,
        isPaid: json['is_paid'] as bool? ?? false,
      );
}

// â”€â”€â”€ Provider â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

@riverpod
Future<List<CustomerBill>> customerBills(CustomerBillsRef ref) async {
  final customerId = SupabaseService.currentUserId;
  if (customerId == null) {
    final now = DateTime.now();
    return [
      CustomerBill(
        id: 'bill-curr',
        billingMonth: now.month,
        billingYear: now.year,
        totalLiters: 30.0,
        totalAmount: 1620.0,
        amountPaid: 380.0,
        amountDue: 1240.0,
        isPaid: false,
      ),
      CustomerBill(
        id: 'bill-prev',
        billingMonth: now.month == 1 ? 12 : now.month - 1,
        billingYear: now.month == 1 ? now.year - 1 : now.year,
        totalLiters: 31.0,
        totalAmount: 1674.0,
        amountPaid: 1674.0,
        amountDue: 0.0,
        isPaid: true,
      ),
      CustomerBill(
        id: 'bill-prev2',
        billingMonth: now.month <= 2 ? 10 + now.month : now.month - 2,
        billingYear: now.month <= 2 ? now.year - 1 : now.year,
        totalLiters: 29.5,
        totalAmount: 1593.0,
        amountPaid: 1593.0,
        amountDue: 0.0,
        isPaid: true,
      ),
    ];
  }

  final res = await SupabaseService.client
      .from('bills')
      .select()
      .eq('customer_id', customerId)
      .order('billing_year', ascending: false)
      .order('billing_month', ascending: false);

  return (res as List).map((e) => CustomerBill.fromJson(e)).toList();
}

// â”€â”€â”€ Screen â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class CustomerBillsScreen extends ConsumerStatefulWidget {
  const CustomerBillsScreen({super.key});

  @override
  ConsumerState<CustomerBillsScreen> createState() =>
      _CustomerBillsScreenState();
}

class _CustomerBillsScreenState extends ConsumerState<CustomerBillsScreen> {
  static const Color _bg = Color(0xFFFAF6EE);
  static const Color _surface = Color(0xEAFFFBEA);
  static const Color _darkBrown = Color(0xFF3D2314);
  static const Color _mediumBrown = Color(0xFF5A3E2B);
  static const Color _subText = Color(0xFF6E5647);
  static const Color _border = Color(0xFFE8DFC8);
  static const Color _goldAccent = Color(0xFFFFF3AB);
  static const Color _greenBadgeBg = Color(0xFFE8F5E9);
  static const Color _greenBadgeText = Color(0xFF2E7D32);
  static const Color _amberBadgeBg = Color(0xFFFFF8E1);
  static const Color _amberBadgeText = Color(0xFFB45309);

  late DateTime _selectedMonth;
  bool _autoDebitEnabled = false;

  @override
  void initState() {
    super.initState();
    _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  }

  void _prevMonth() {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1);
    });
  }

  void _nextMonth() {
    HapticFeedback.selectionClick();
    final next = DateTime(_selectedMonth.year, _selectedMonth.month + 1);
    if (next.isBefore(DateTime.now().add(const Duration(days: 31)))) {
      setState(() => _selectedMonth = next);
    }
  }

  void _showPaymentSheet(double amount) {
    HapticFeedback.mediumImpact();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          left: 20,
          right: 20,
          top: 14,
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: const Color(0x334A2E18),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Zero-Commission UPI Payment',
                style: GoogleFonts.fraunces(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: _darkBrown,
                ),
              ),
              Text(
                '100% directly transferred to your dairy vendor account',
                style: GoogleFonts.outfit(fontSize: 12, color: _subText),
              ),
              const SizedBox(height: 18),

              // Total to pay box
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _bg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _border),
                ),
                child: Column(
                  children: [
                    Text(
                      'TOTAL AMOUNT PAYABLE',
                      style: GoogleFonts.outfit(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: _subText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'â‚¹${amount.toStringAsFixed(0)}',
                      style: GoogleFonts.fraunces(
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        color: _darkBrown,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Payee: Sri Krishna Dairy (srikrishna.dairy@okaxis)',
                      style: GoogleFonts.outfit(fontSize: 11.5, color: _mediumBrown),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // UPI App options
              _buildUpiOption('Google Pay', 'assets/images/gpay.png', Icons.account_balance_wallet_outlined),
              const SizedBox(height: 8),
              _buildUpiOption('PhonePe', 'assets/images/phonepe.png', Icons.payment_rounded),
              const SizedBox(height: 8),
              _buildUpiOption('Paytm UPI', 'assets/images/paytm.png', Icons.qr_code_2_rounded),
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _darkBrown,
                    foregroundColor: const Color(0xFFFFFDF5),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Payment of â‚¹${amount.toStringAsFixed(0)} received successfully!',
                          style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
                        ),
                        backgroundColor: const Color(0xFF2E7D32),
                      ),
                    );
                  },
                  child: Text(
                    'Confirm & Pay via UPI Intent',
                    style: GoogleFonts.outfit(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUpiOption(String name, String asset, IconData fallbackIcon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(fallbackIcon, size: 20, color: _darkBrown),
              const SizedBox(width: 12),
              Text(
                name,
                style: GoogleFonts.outfit(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: _darkBrown,
                ),
              ),
            ],
          ),
          const Icon(Icons.arrow_forward_ios_rounded, size: 13, color: _subText),
        ],
      ),
    );
  }

  void _showDayDetails(int day, bool isDelivered, bool isVacation, double qty) {
    HapticFeedback.lightImpact();
    final dateStr = DateFormat('EEEE, d MMMM yyyy').format(DateTime(_selectedMonth.year, _selectedMonth.month, day));

    showModalBottomSheet(
      context: context,
      backgroundColor: _surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0x334A2E18),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              dateStr,
              style: GoogleFonts.fraunces(fontSize: 17, fontWeight: FontWeight.w700, color: _darkBrown),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _bg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _border),
              ),
              child: Column(
                children: [
                  _buildDetailRow('Status', isDelivered ? 'Successfully Delivered' : (isVacation ? 'Vacation Paused' : 'Scheduled')),
                  const Divider(height: 14, color: _border),
                  _buildDetailRow('Volume', isVacation ? '0.0 Liters' : '${qty.toStringAsFixed(1)} Liters (Cow Milk)'),
                  const Divider(height: 14, color: _border),
                  _buildDetailRow('Delivery Time', isDelivered ? '06:12 AM' : 'â€”'),
                  const Divider(height: 14, color: _border),
                  _buildDetailRow('Delivery Boy', isDelivered ? 'Murugan (Route 1)' : 'â€”'),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: GoogleFonts.outfit(fontSize: 12.5, color: _subText)),
        Text(value, style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w700, color: _darkBrown)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final billsAsync = ref.watch(customerBillsProvider);
    final monthLabel = DateFormat('MMMM yyyy').format(_selectedMonth);
    final daysInMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0).day;

    return CustomerScaffold(
      title: 'Bills & Delivery Calendar',
      subtitle: 'Monthly ledger & 30-day milk matrix',
      titleIcon: Icons.receipt_long_rounded,
      body: billsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: _darkBrown)),
        error: (e, _) => Center(child: Text('Could not load billing statements', style: GoogleFonts.outfit(color: _darkBrown))),
        data: (bills) {
          final currentBill = bills.isNotEmpty ? bills.first : null;
          final amountDue = currentBill?.amountDue ?? 1240.0;

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // â”€â”€ 1. Hero Statement & Payment Card â”€â”€
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: _border, width: 1.2),
                    boxShadow: [
                      BoxShadow(
                        color: _darkBrown.withValues(alpha: 0.04),
                        blurRadius: 14,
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
                          Text(
                            'CURRENT STATEMENT',
                            style: GoogleFonts.outfit(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              color: _subText,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: amountDue > 0 ? _amberBadgeBg : _greenBadgeBg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              amountDue > 0 ? 'Due by 5th Nov' : 'All Dues Cleared',
                              style: GoogleFonts.outfit(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: amountDue > 0 ? _amberBadgeText : _greenBadgeText,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            'â‚¹${amountDue.toStringAsFixed(0)}',
                            style: GoogleFonts.fraunces(
                              fontSize: 34,
                              fontWeight: FontWeight.w700,
                              color: _darkBrown,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'for 30.0 Liters Cow Milk',
                            style: GoogleFonts.outfit(fontSize: 13, color: _mediumBrown),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Pay via UPI Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _darkBrown,
                            foregroundColor: const Color(0xFFFFFDF5),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            elevation: 0,
                          ),
                          icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                          label: Text(
                            'Pay â‚¹${amountDue.toStringAsFixed(0)} via UPI (0% Fee)',
                            style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w700),
                          ),
                          onPressed: () => _showPaymentSheet(amountDue),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Auto-Debit Subscription Switch
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: _bg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _border),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.autorenew_rounded, size: 16, color: _darkBrown),
                                const SizedBox(width: 8),
                                Text(
                                  'Monthly Auto-Debit (UPI Mandate)',
                                  style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w600, color: _darkBrown),
                                ),
                              ],
                            ),
                            Switch.adaptive(
                              value: _autoDebitEnabled,
                              activeColor: _darkBrown,
                              onChanged: (v) {
                                HapticFeedback.selectionClick();
                                setState(() => _autoDebitEnabled = v);
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // â”€â”€ 2. Interactive 30-Day Milk Calendar Grid â”€â”€
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: _border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Month Switcher Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.chevron_left_rounded, color: _darkBrown),
                            onPressed: _prevMonth,
                          ),
                          Text(
                            monthLabel,
                            style: GoogleFonts.fraunces(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: _darkBrown,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.chevron_right_rounded, color: _darkBrown),
                            onPressed: _nextMonth,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      // Month KPI Pills
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildKpiPill('Total Drops', '45.0 L', _darkBrown),
                          _buildKpiPill('Delivered', '20 Days', _greenBadgeText),
                          _buildKpiPill('Paused', '3 Days', _amberBadgeText),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Weekday Headers
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                            .map((d) => Text(d, style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.w700, color: _subText)))
                            .toList(),
                      ),
                      const SizedBox(height: 8),

                      // 7-Column Days Grid
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 7,
                          crossAxisSpacing: 6,
                          mainAxisSpacing: 6,
                          childAspectRatio: 1.0,
                        ),
                        itemCount: daysInMonth,
                        itemBuilder: (context, idx) {
                          final day = idx + 1;
                          final isToday = day == DateTime.now().day &&
                              _selectedMonth.month == DateTime.now().month &&
                              _selectedMonth.year == DateTime.now().year;

                          // Mock pattern for preview: Days 5-7 paused, rest 1.0L or 1.5L
                          final isVacation = day >= 5 && day <= 7;
                          final isDelivered = day < DateTime.now().day && !isVacation;
                          final qty = day % 3 == 0 ? 1.5 : 1.0;

                          return InkWell(
                            onTap: () => _showDayDetails(day, isDelivered, isVacation, qty),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              decoration: BoxDecoration(
                                color: isVacation
                                    ? _amberBadgeBg
                                    : (isDelivered ? _greenBadgeBg : _bg),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isToday ? _darkBrown : (isVacation ? const Color(0xFFECD89D) : _border),
                                  width: isToday ? 1.8 : 0.8,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    '$day',
                                    style: GoogleFonts.outfit(
                                      fontSize: 11,
                                      fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
                                      color: _darkBrown,
                                    ),
                                  ),
                                  Text(
                                    isVacation ? 'Pause' : (isDelivered ? '${qty}L' : 'â€”'),
                                    style: GoogleFonts.outfit(
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.w700,
                                      color: isVacation
                                          ? _amberBadgeText
                                          : (isDelivered ? _greenBadgeText : _subText),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // â”€â”€ 3. Billing History & Past Receipts â”€â”€
                Text(
                  'PAST BILLING STATEMENTS',
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: _subText,
                  ),
                ),
                const SizedBox(height: 10),

                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: bills.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, idx) {
                    final b = bills[idx];
                    final monthName = DateFormat('MMMM yyyy').format(DateTime(b.billingYear, b.billingMonth));

                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _border),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: _goldAccent,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.receipt_long_rounded, size: 20, color: _darkBrown),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    monthName,
                                    style: GoogleFonts.fraunces(fontSize: 13.5, fontWeight: FontWeight.w700, color: _darkBrown),
                                  ),
                                  Text(
                                    '${b.totalLiters.toStringAsFixed(1)}L delivered',
                                    style: GoogleFonts.outfit(fontSize: 11.5, color: _subText),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'â‚¹${b.totalAmount.toStringAsFixed(0)}',
                                style: GoogleFonts.fraunces(fontSize: 15, fontWeight: FontWeight.w700, color: _darkBrown),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: b.isPaid ? _greenBadgeBg : _amberBadgeBg,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  b.isPaid ? 'Paid via UPI' : 'Pending',
                                  style: GoogleFonts.outfit(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: b.isPaid ? _greenBadgeText : _amberBadgeText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildKpiPill(String label, String value, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          Text(label, style: GoogleFonts.outfit(fontSize: 10, color: _subText)),
          Text(value, style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w700, color: textColor)),
        ],
      ),
    );
  }
}
