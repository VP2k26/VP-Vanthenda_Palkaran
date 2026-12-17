import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../../core/widgets/manager_scaffold.dart';
import '../../../../../core/widgets/payment_success_dialog.dart';
import '../../../../../core/upi/upi_helper.dart';
import '../../../../../core/services/whatsapp_reminder_helper.dart';
import '../../../data/repositories/billing_repository.dart';
import '../../providers/billing_provider.dart';

class PaymentsScreen extends ConsumerWidget {
  const PaymentsScreen({super.key});

  // â”€â”€ Brand palette â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
  static const Color _surface     = Color(0xEAFFFBEA);
  static const Color _darkBrown   = Color(0xFF3D2314);
  static const Color _mediumBrown = Color(0xFF5A3E2B);
  static const Color _subText     = Color(0xFF6E5647);
  static const Color _border      = Color(0xFFE8DFC8);
  static const Color _goldAccent  = Color(0xFFFFF3AB);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final billsAsync   = ref.watch(currentMonthBillsProvider);
    final pendingAsync = ref.watch(totalPendingAmountProvider);

    return ManagerScaffold(
      title: 'Bill Collections',
      subtitle: 'Customer payment management',
      titleIcon: Icons.payments_rounded,
      body: Column(
        children: [
          // â”€â”€ Summary hero card â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
          pendingAsync.when(
            loading: () => LinearProgressIndicator(
              color: _darkBrown,
              backgroundColor: _border,
            ),
            error: (_, __) => const SizedBox.shrink(),
            data: (pending) => Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 20,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF4A2E18), Color(0xFF3D2314)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x303D2314),
                      blurRadius: 18,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pending Collections',
                            style: GoogleFonts.outfit(
                              color: Colors.white70,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'â‚¹${pending.toStringAsFixed(0)}',
                            style: GoogleFonts.fraunces(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: _goldAccent.withOpacity(0.25),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'UPI & cash collections',
                              style: GoogleFonts.outfit(
                                color: _goldAccent,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.qr_code_2,
                        size: 28,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // â”€â”€ Bill list â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
          Expanded(
            child: billsAsync.when(
              loading: () => Center(
                child: CircularProgressIndicator(color: _darkBrown),
              ),
              error: (e, _) => Center(
                child: Text(
                  'Error: $e',
                  style: GoogleFonts.outfit(color: _subText, fontSize: 14),
                ),
              ),
              data: (bills) {
                final unpaid = bills.where((b) => !b.isPaid).toList();
                if (unpaid.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: const BoxDecoration(
                            color: Color(0xFFE2F4EA),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check_circle_outline,
                            size: 40,
                            color: Color(0xFF2E7D52),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'All collections completed!',
                          style: GoogleFonts.fraunces(
                            color: _darkBrown,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Every customer has been billed for this month.',
                          style: GoogleFonts.outfit(
                            color: _subText,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: unpaid.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) => _PendingPaymentCard(
                    bill: unpaid[i],
                    surface: _surface,
                    darkBrown: _darkBrown,
                    mediumBrown: _mediumBrown,
                    subText: _subText,
                    border: _border,
                    onCollect: () =>
                        _showUpiCollectionModal(context, ref, unpaid[i]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showUpiCollectionModal(
    BuildContext context,
    WidgetRef ref,
    BillModel bill,
  ) {
    const defaultUpiId    = 'paalkaran@oksbi';
    const defaultPayeeName = 'Vanthenda Paalkaran';
    final upiUri = UpiPaymentHelper.buildUpiUri(
      upiId: defaultUpiId,
      payeeName: defaultPayeeName,
      amount: bill.amountDue,
      billReference: bill.id,
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Color(0xFFF7F2E7),
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Handle
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: _border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Customer Bill Collection',
              style: GoogleFonts.fraunces(
                color: _darkBrown,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${bill.customerName} â€¢ Month ${bill.billingMonth}/${bill.billingYear}',
              style: GoogleFonts.outfit(
                color: _subText,
                fontSize: 13.5,
              ),
            ),
            const SizedBox(height: 18),

            // QR code card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _border, width: 1.2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x08000000),
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: QrImageView(
                data: upiUri,
                version: QrVersions.auto,
                size: 180.0,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Show this QR code for the customer to scan & pay',
              style: GoogleFonts.outfit(
                color: _subText,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'â‚¹${bill.amountDue.toStringAsFixed(0)}',
              style: GoogleFonts.fraunces(
                color: _darkBrown,
                fontSize: 28,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),

            // Confirm UPI
            GestureDetector(
              onTap: () async {
                HapticFeedback.lightImpact();
                await ref
                    .read(billingNotifierProvider.notifier)
                    .recordPayment(
                      billId: bill.id,
                      amount: bill.amountDue,
                      method: 'upi',
                    );
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  PaymentSuccessDialog.show(
                    context,
                    amount: bill.amountDue,
                    customerName: bill.customerName,
                    billReference: bill.id,
                    paymentMethod: 'Direct UPI Transfer',
                    onDismiss: () {},
                  );
                }
              },
              child: Container(
                width: double.infinity,
                height: 52,
                decoration: BoxDecoration(
                  color: _darkBrown,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: const [
                    BoxShadow(color: Color(0x303D2314), blurRadius: 10, offset: Offset(0, 3)),
                  ],
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.check_circle_outline, color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      'Confirm UPI Received (â‚¹${bill.amountDue.toStringAsFixed(0)})',
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Record Cash
            GestureDetector(
              onTap: () async {
                HapticFeedback.lightImpact();
                await ref
                    .read(billingNotifierProvider.notifier)
                    .recordPayment(
                      billId: bill.id,
                      amount: bill.amountDue,
                      method: 'cash',
                    );
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  PaymentSuccessDialog.show(
                    context,
                    amount: bill.amountDue,
                    customerName: bill.customerName,
                    billReference: bill.id,
                    paymentMethod: 'Cash Settlement',
                    onDismiss: () {},
                  );
                }
              },
              child: Container(
                width: double.infinity,
                height: 48,
                decoration: BoxDecoration(
                  color: _surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _border, width: 1.4),
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.payments_outlined, color: _mediumBrown, size: 18),
                    const SizedBox(width: 8),
                    Text(
                      'Record Cash Collected (â‚¹${bill.amountDue.toStringAsFixed(0)})',
                      style: GoogleFonts.outfit(
                        color: _mediumBrown,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),

            // WhatsApp
            TextButton.icon(
              icon: const Icon(Icons.chat_bubble_outline,
                  color: Color(0xFF25D366), size: 18),
              label: Text(
                'Send Bill Invoice via WhatsApp',
                style: GoogleFonts.outfit(
                  color: const Color(0xFF25D366),
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              onPressed: () {
                WhatsAppReminderHelper.sendWhatsAppReminder(
                  phone: '9840123456',
                  bill: bill,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
//  Pending Payment Card
// â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class _PendingPaymentCard extends StatelessWidget {
  final BillModel bill;
  final VoidCallback onCollect;
  final Color surface;
  final Color darkBrown;
  final Color mediumBrown;
  final Color subText;
  final Color border;

  const _PendingPaymentCard({
    required this.bill,
    required this.onCollect,
    required this.surface,
    required this.darkBrown,
    required this.mediumBrown,
    required this.subText,
    required this.border,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onCollect();
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white, width: 1.2),
          boxShadow: const [
            BoxShadow(color: Color(0x06000000), blurRadius: 10, offset: Offset(0, 3)),
          ],
        ),
        child: Row(
          children: [
            // Icon
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(Icons.qr_code_2, color: darkBrown, size: 22),
            ),
            const SizedBox(width: 14),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    bill.customerName,
                    style: GoogleFonts.outfit(
                      color: darkBrown,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Month ${bill.billingMonth}/${bill.billingYear} â€¢ Tap to collect',
                    style: GoogleFonts.outfit(
                      color: subText,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
            // Amount + badge
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'â‚¹${bill.amountDue.toStringAsFixed(0)}',
                  style: GoogleFonts.fraunces(
                    color: darkBrown,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF3CD),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    'Unpaid Due',
                    style: GoogleFonts.outfit(
                      color: const Color(0xFFB06B00),
                      fontWeight: FontWeight.w700,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
