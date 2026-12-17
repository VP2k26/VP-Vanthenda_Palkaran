import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../../../core/widgets/manager_scaffold.dart';

// â”€â”€ Model â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class VacationRequest {
  final String id;
  final String customerId;
  final String customerName;
  final DateTime fromDate;
  final DateTime toDate;
  final String? reason;
  final String status;

  const VacationRequest({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.fromDate,
    required this.toDate,
    this.reason,
    required this.status,
  });

  factory VacationRequest.fromJson(Map<String, dynamic> json) =>
      VacationRequest(
        id: json['id'] as String,
        customerId: json['customer_id'] as String,
        customerName: json['customers'] != null
            ? (json['customers']['full_name'] as String? ?? 'Unknown')
            : 'Unknown',
        fromDate: DateTime.parse(json['from_date'] as String),
        toDate: DateTime.parse(json['to_date'] as String),
        reason: json['reason'] as String?,
        status: json['status'] as String? ?? 'pending',
      );
}

// â”€â”€ Notifier â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class VacationNotifier extends Notifier<AsyncValue<List<VacationRequest>>> {
  @override
  AsyncValue<List<VacationRequest>> build() {
    Future.microtask(_load);
    return const AsyncValue.loading();
  }

  Future<void> _load() async {
    // â”€â”€ DEV MOCK DATA MODE â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
    state = AsyncData([
      VacationRequest(
        id: 'vac-1',
        customerId: 'c-2',
        customerName: 'Priya Sharma',
        fromDate: DateTime.now().add(const Duration(days: 2)),
        toDate: DateTime.now().add(const Duration(days: 6)),
        reason: 'Family trip to Bangalore',
        status: 'pending',
      ),
      VacationRequest(
        id: 'vac-2',
        customerId: 'c-4',
        customerName: 'Deepa Patel',
        fromDate: DateTime.now().subtract(const Duration(days: 10)),
        toDate: DateTime.now().subtract(const Duration(days: 7)),
        reason: 'Out of town',
        status: 'approved',
      ),
    ]);

    /*
    // â”€â”€ PRODUCTION SUPABASE QUERY (Uncomment when ready) â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
    final vendorId = SupabaseService.currentUserId;
    if (vendorId == null) {
      state = const AsyncData([]);
      return;
    }
    try {
      final res = await SupabaseService.client
          .from('vacation_requests')
          .select('*, customers(full_name)')
          .eq('vendor_id', vendorId)
          .order('from_date', ascending: false);
      state = AsyncData(
          (res as List).map((e) => VacationRequest.fromJson(e)).toList());
    } on Exception catch (e) {
      state = AsyncError(e, StackTrace.current);
    }
    // â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
    */
  }

  Future<void> approve(String id) async {
    final current = state.value ?? [];
    state = AsyncData(
      current
          .map(
            (r) => r.id == id
                ? VacationRequest(
                    id: r.id,
                    customerId: r.customerId,
                    customerName: r.customerName,
                    fromDate: r.fromDate,
                    toDate: r.toDate,
                    reason: r.reason,
                    status: 'approved',
                  )
                : r,
          )
          .toList(),
    );
  }

  Future<void> reject(String id) async {
    final current = state.value ?? [];
    state = AsyncData(
      current
          .map(
            (r) => r.id == id
                ? VacationRequest(
                    id: r.id,
                    customerId: r.customerId,
                    customerName: r.customerName,
                    fromDate: r.fromDate,
                    toDate: r.toDate,
                    reason: r.reason,
                    status: 'rejected',
                  )
                : r,
          )
          .toList(),
    );
  }
}

final vacationNotifierProvider =
    NotifierProvider<VacationNotifier, AsyncValue<List<VacationRequest>>>(
      () => VacationNotifier(),
    );

// â”€â”€ Screen â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class VacationModeScreen extends ConsumerWidget {
  const VacationModeScreen({super.key});

  // Brand palette
  static const Color _surface     = Color(0xEAFFFBEA);
  static const Color _darkBrown   = Color(0xFF3D2314);
  static const Color _mediumBrown = Color(0xFF5A3E2B);
  static const Color _subText     = Color(0xFF6E5647);
  static const Color _border      = Color(0xFFE8DFC8);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vacState = ref.watch(vacationNotifierProvider);

    return ManagerScaffold(
      title: 'Vacation Requests',
      subtitle: 'Customer pause & holiday requests',
      titleIcon: Icons.beach_access_rounded,
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh_rounded, color: Color(0xFF3D2314)),
          onPressed: () {
            HapticFeedback.lightImpact();
            ref.invalidate(vacationNotifierProvider);
          },
        ),
      ],
      body: vacState.when(
        loading: () => Center(
          child: CircularProgressIndicator(color: _darkBrown),
        ),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 70,
                  height: 70,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFEBEE),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.error_outline,
                      color: Color(0xFFD32F2F), size: 36),
                ),
                const SizedBox(height: 14),
                Text(
                  'Could not load requests',
                  style: GoogleFonts.fraunces(
                    color: _darkBrown,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$e',
                  style: GoogleFonts.outfit(color: _subText, fontSize: 13),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
        data: (requests) {
          if (requests.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: _border.withOpacity(0.5),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.beach_access_outlined,
                      size: 38,
                      color: _subText,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No vacation requests',
                    style: GoogleFonts.fraunces(
                      color: _darkBrown,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Customer pause requests will appear here.',
                    style: GoogleFonts.outfit(
                      color: _subText,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            );
          }

          final pending = requests.where((r) => r.status == 'pending').toList();
          final others  = requests.where((r) => r.status != 'pending').toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              if (pending.isNotEmpty) ...[
                _SectionHeader(
                  label: 'Pending Approval',
                  count: pending.length,
                  badgeColor: const Color(0xFFFFF3CD),
                  badgeText: const Color(0xFFB06B00),
                  darkBrown: _darkBrown,
                  subText: _subText,
                ),
                const SizedBox(height: 10),
                ...pending.map(
                  (r) => _VacationCard(
                    request: r,
                    surface: _surface,
                    darkBrown: _darkBrown,
                    mediumBrown: _mediumBrown,
                    subText: _subText,
                    border: _border,
                    onApprove: () {
                      HapticFeedback.lightImpact();
                      ref
                          .read(vacationNotifierProvider.notifier)
                          .approve(r.id);
                    },
                    onReject: () {
                      HapticFeedback.lightImpact();
                      ref
                          .read(vacationNotifierProvider.notifier)
                          .reject(r.id);
                    },
                  ),
                ),
                const SizedBox(height: 20),
              ],
              if (others.isNotEmpty) ...[
                _SectionHeader(
                  label: 'Past Requests',
                  count: others.length,
                  badgeColor: _border,
                  badgeText: _subText,
                  darkBrown: _darkBrown,
                  subText: _subText,
                ),
                const SizedBox(height: 10),
                ...others.map(
                  (r) => _VacationCard(
                    request: r,
                    surface: _surface,
                    darkBrown: _darkBrown,
                    mediumBrown: _mediumBrown,
                    subText: _subText,
                    border: _border,
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

// â”€â”€ Section Header â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class _SectionHeader extends StatelessWidget {
  final String label;
  final int count;
  final Color badgeColor;
  final Color badgeText;
  final Color darkBrown;
  final Color subText;

  const _SectionHeader({
    required this.label,
    required this.count,
    required this.badgeColor,
    required this.badgeText,
    required this.darkBrown,
    required this.subText,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: GoogleFonts.fraunces(
            color: darkBrown,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: badgeColor,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '$count',
            style: GoogleFonts.outfit(
              color: badgeText,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

// â”€â”€ Vacation Card â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class _VacationCard extends StatelessWidget {
  final VacationRequest request;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;
  final Color surface;
  final Color darkBrown;
  final Color mediumBrown;
  final Color subText;
  final Color border;

  const _VacationCard({
    required this.request,
    required this.surface,
    required this.darkBrown,
    required this.mediumBrown,
    required this.subText,
    required this.border,
    this.onApprove,
    this.onReject,
  });

  Color get _statusBg {
    switch (request.status) {
      case 'approved':
        return const Color(0xFFE2F4EA);
      case 'rejected':
        return const Color(0xFFFFEBEE);
      default:
        return const Color(0xFFFFF3CD);
    }
  }

  Color get _statusFg {
    switch (request.status) {
      case 'approved':
        return const Color(0xFF2E7D52);
      case 'rejected':
        return const Color(0xFFD32F2F);
      default:
        return const Color(0xFFB06B00);
    }
  }

  String get _statusEmoji {
    switch (request.status) {
      case 'approved':
        return 'âœ…';
      case 'rejected':
        return 'âŒ';
      default:
        return 'â³';
    }
  }

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd MMM');
    final dayCount =
        request.toDate.difference(request.fromDate).inDays + 1;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white, width: 1.2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Beach icon
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8E1),
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: const Text('ðŸ–ï¸', style: TextStyle(fontSize: 20)),
              ),
              const SizedBox(width: 12),
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.customerName,
                      style: GoogleFonts.outfit(
                        color: darkBrown,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${fmt.format(request.fromDate)} â€” ${fmt.format(request.toDate)}  â€¢  $dayCount days',
                      style: GoogleFonts.outfit(
                        color: subText,
                        fontSize: 12.5,
                      ),
                    ),
                    if (request.reason != null &&
                        request.reason!.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        '"${request.reason}"',
                        style: GoogleFonts.outfit(
                          color: mediumBrown,
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Status badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _statusBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$_statusEmoji ${request.status.toUpperCase()}',
                  style: GoogleFonts.outfit(
                    color: _statusFg,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ],
          ),

          // Action buttons for pending
          if (onApprove != null || onReject != null) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                if (onReject != null)
                  Expanded(
                    child: GestureDetector(
                      onTap: onReject,
                      child: Container(
                        height: 40,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFEBEE),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(0xFFFFCDD2),
                            width: 1.2,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Reject',
                          style: GoogleFonts.outfit(
                            color: const Color(0xFFD32F2F),
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (onApprove != null && onReject != null)
                  const SizedBox(width: 10),
                if (onApprove != null)
                  Expanded(
                    child: GestureDetector(
                      onTap: onApprove,
                      child: Container(
                        height: 40,
                        decoration: BoxDecoration(
                          color: darkBrown,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x20000000),
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Approve',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
