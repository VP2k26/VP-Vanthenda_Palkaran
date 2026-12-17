import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../../core/database/mock_data.dart';
import '../../../../../core/widgets/manager_scaffold.dart';

part 'emergency_requests_screen.g.dart';

class EmergencyRequest {
  final String id;
  final String customerId;
  final String customerName;
  final String type;
  final String note;
  final DateTime requestDate;
  final bool isResolved;

  const EmergencyRequest({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.type,
    required this.note,
    required this.requestDate,
    required this.isResolved,
  });

  factory EmergencyRequest.fromJson(Map<String, dynamic> json) =>
      EmergencyRequest(
        id: json['id'] as String,
        customerId: json['customer_id'] as String,
        customerName: json['customers'] != null
            ? (json['customers']['full_name'] as String? ?? 'Unknown')
            : 'Unknown',
        type: json['type'] as String? ?? 'general',
        note: json['note'] as String? ?? '',
        requestDate: DateTime.parse(json['request_date'] as String),
        isResolved: json['is_resolved'] as bool? ?? false,
      );
}

@riverpod
class EmergencyNotifier extends _$EmergencyNotifier {
  @override
  AsyncValue<List<EmergencyRequest>> build() {
    Future.microtask(_load);
    return const AsyncValue.loading();
  }

  Future<void> _load() async {
    // â”€â”€ DEV MOCK DATA MODE â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
    state = AsyncData([
      EmergencyRequest(
        id: 'emg-1',
        customerId: 'c-1',
        customerName: 'Ramesh Kumar',
        type: 'Extra Milk (+1L)',
        note: 'Guests arriving for dinner, need 1L extra tonight',
        requestDate: DateTime.now(),
        isResolved: false,
      ),
      EmergencyRequest(
        id: 'emg-2',
        customerId: 'c-3',
        customerName: 'Anbu Selvan',
        type: 'Cancel Morning Delivery',
        note: 'Not at home today, please cancel morning delivery',
        requestDate: DateTime.now().subtract(const Duration(days: 1)),
        isResolved: true,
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
          .from('emergency_requests')
          .select('*, customers(full_name)')
          .eq('vendor_id', vendorId)
          .order('request_date', ascending: false);
      state = AsyncData(
          (res as List).map((e) => EmergencyRequest.fromJson(e)).toList());
    } on Exception catch (e) {
      state = AsyncError(e, StackTrace.current);
    }
    // â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
    */
  }

  Future<void> resolve(String id) async {
    final current = state.value ?? [];
    state = AsyncData(
      current
          .map(
            (r) => r.id == id
                ? EmergencyRequest(
                    id: r.id,
                    customerId: r.customerId,
                    customerName: r.customerName,
                    type: r.type,
                    note: r.note,
                    requestDate: r.requestDate,
                    isResolved: true,
                  )
                : r,
          )
          .toList(),
    );
  }
}

class EmergencyRequestsScreen extends ConsumerStatefulWidget {
  const EmergencyRequestsScreen({super.key});

  @override
  ConsumerState<EmergencyRequestsScreen> createState() =>
      _EmergencyRequestsScreenState();
}

class _EmergencyRequestsScreenState extends ConsumerState<EmergencyRequestsScreen> {
  String _selectedFilter = 'All'; // 'All', 'Pending', 'Resolved'

  static const Color _darkBrown = Color(0xFF3D2314);
  static const Color _mediumBrown = Color(0xFF5A3E2B);
  static const Color _cardBorder = Color(0xFFEADBCE);

  Future<void> _makePhoneCall(String phone) async {
    final clean = phone.replaceAll(RegExp(r'\D'), '');
    if (clean.isEmpty) return;
    final Uri launchUri = Uri(scheme: 'tel', path: clean);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(emergencyNotifierProvider);

    return ManagerScaffold(
      title: 'Emergency Requests',
      subtitle: 'Urgent extra milk & customer alerts',
      titleIcon: Icons.notifications_active_rounded,
      actions: [
        IconButton(
          tooltip: 'Refresh Requests',
          icon: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3AB),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFECD89D), width: 1),
            ),
            child: const Icon(Icons.refresh_rounded, size: 18, color: _darkBrown),
          ),
          onPressed: () => ref.invalidate(emergencyNotifierProvider),
        ),
      ],
      body: state.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: _darkBrown),
        ),
        error: (e, _) => Center(
          child: Text(
            'Error: $e',
            style: GoogleFonts.outfit(color: const Color(0xFFDC2626)),
          ),
        ),
        data: (requests) {
          final pendingCount = requests.where((r) => !r.isResolved).length;
          final resolvedCount = requests.where((r) => r.isResolved).length;

          final filteredRequests = requests.where((r) {
            if (_selectedFilter == 'Pending') return !r.isResolved;
            if (_selectedFilter == 'Resolved') return r.isResolved;
            return true;
          }).toList();

          return Column(
            children: [
              // â”€â”€ Filter Segment Bar â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                child: Row(
                  children: [
                    _buildFilterPill(
                      label: 'All (${requests.length})',
                      isSelected: _selectedFilter == 'All',
                      onSelect: () => setState(() => _selectedFilter = 'All'),
                    ),
                    const SizedBox(width: 8),
                    _buildFilterPill(
                      label: 'Pending ($pendingCount)',
                      isSelected: _selectedFilter == 'Pending',
                      highlightColor: pendingCount > 0 ? const Color(0xFFD97706) : null,
                      onSelect: () => setState(() => _selectedFilter = 'Pending'),
                    ),
                    const SizedBox(width: 8),
                    _buildFilterPill(
                      label: 'Resolved ($resolvedCount)',
                      isSelected: _selectedFilter == 'Resolved',
                      onSelect: () => setState(() => _selectedFilter = 'Resolved'),
                    ),
                  ],
                ),
              ),

              // â”€â”€ Request Cards List â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
              Expanded(
                child: filteredRequests.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: const BoxDecoration(
                                  color: Color(0xFFFFF3AB),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.check_circle_outline_rounded,
                                  size: 36,
                                  color: _darkBrown,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'No Requests Found',
                                style: GoogleFonts.fraunces(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: _darkBrown,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _selectedFilter == 'Pending'
                                    ? 'All urgent delivery alerts are handled!'
                                    : 'No emergency notifications recorded.',
                                style: GoogleFonts.outfit(
                                  fontSize: 13,
                                  color: _mediumBrown,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                        itemCount: filteredRequests.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, i) {
                          final item = filteredRequests[i];
                          final customer = MockDataStore.customers.firstWhere(
                            (c) => c.id == item.customerId,
                            orElse: () => MockDataStore.customers.first,
                          );

                          return _RequestCard(
                            request: item,
                            customerPhone: customer.phone,
                            onCall: () => _makePhoneCall(customer.phone),
                            onResolve: item.isResolved
                                ? null
                                : () {
                                    ref
                                        .read(emergencyNotifierProvider.notifier)
                                        .resolve(item.id);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Request marked as resolved!'),
                                        backgroundColor: Color(0xFF2E7D32),
                                      ),
                                    );
                                  },
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildFilterPill({
    required String label,
    required bool isSelected,
    Color? highlightColor,
    required VoidCallback onSelect,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onSelect,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? _darkBrown : const Color(0xFFFFFDF5),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? _darkBrown : _cardBorder,
              width: 1.1,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
              color: isSelected ? const Color(0xFFFFFDF5) : (highlightColor ?? _darkBrown),
            ),
          ),
        ),
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  final EmergencyRequest request;
  final String customerPhone;
  final VoidCallback onCall;
  final VoidCallback? onResolve;

  static const Color _darkBrown = Color(0xFF3D2314);
  static const Color _mediumBrown = Color(0xFF5A3E2B);
  static const Color _cardBorder = Color(0xFFEADBCE);

  const _RequestCard({
    required this.request,
    required this.customerPhone,
    required this.onCall,
    this.onResolve,
  });

  @override
  Widget build(BuildContext context) {
    final isExtraMilk = request.type.toLowerCase().contains('extra') ||
        request.type.toLowerCase().contains('milk');
    final isCancel = request.type.toLowerCase().contains('cancel') ||
        request.type.toLowerCase().contains('pause');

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
          // â”€â”€ Header Row: Icon, Customer Name, Status Badge â”€â”€â”€â”€â”€â”€â”€
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: request.isResolved
                      ? const Color(0xFFE8F5E9)
                      : isExtraMilk
                      ? const Color(0xFFFFF8E1)
                      : isCancel
                      ? const Color(0xFFF3E5F5)
                      : const Color(0xFFFFEBEE),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: request.isResolved
                        ? const Color(0xFF81C784)
                        : isExtraMilk
                        ? const Color(0xFFFFD54F)
                        : isCancel
                        ? const Color(0xFFCE93D8)
                        : const Color(0xFFEF9A9A),
                    width: 0.9,
                  ),
                ),
                child: Icon(
                  request.isResolved
                      ? Icons.check_circle_rounded
                      : isExtraMilk
                      ? Icons.bolt_rounded
                      : isCancel
                      ? Icons.beach_access_rounded
                      : Icons.warning_amber_rounded,
                  color: request.isResolved
                      ? const Color(0xFF2E7D32)
                      : isExtraMilk
                      ? const Color(0xFFD97706)
                      : isCancel
                      ? const Color(0xFF7B1FA2)
                      : const Color(0xFFC62828),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.customerName,
                      style: GoogleFonts.fraunces(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: _darkBrown,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${request.type} â€¢ ${DateFormat('dd MMM, h:mm a').format(request.requestDate)}',
                      style: GoogleFonts.outfit(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: _mediumBrown,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: request.isResolved
                      ? const Color(0xFFE8F5E9)
                      : const Color(0xFFFFF3AB),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: request.isResolved
                        ? const Color(0xFF81C784)
                        : const Color(0xFFECD89D),
                    width: 0.8,
                  ),
                ),
                child: Text(
                  request.isResolved ? 'Resolved' : 'Pending',
                  style: GoogleFonts.outfit(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: request.isResolved
                        ? const Color(0xFF1B5E20)
                        : _darkBrown,
                  ),
                ),
              ),
            ],
          ),

          // â”€â”€ Note Block â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
          if (request.note.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFAF6EE),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFEFE8DB), width: 0.9),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 13,
                    color: _mediumBrown,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      request.note,
                      style: GoogleFonts.outfit(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFF4A3425),
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 12),

          // â”€â”€ Action Buttons â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
          Row(
            children: [
              // Symbol-only Call Button
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onCall,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAF6EE),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0x334A2E18), width: 0.9),
                    ),
                    child: const Icon(
                      Icons.phone_rounded,
                      size: 15,
                      color: _darkBrown,
                    ),
                  ),
                ),
              ),
              const Spacer(),

              // Resolve Action Button
              if (onResolve != null)
                ElevatedButton.icon(
                  icon: const Icon(Icons.check_rounded, size: 15),
                  label: const Text('Mark Handled'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _darkBrown,
                    foregroundColor: const Color(0xFFFFFDF5),
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    textStyle: GoogleFonts.outfit(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onPressed: onResolve,
                )
              else
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_circle_outline_rounded,
                      size: 14,
                      color: Color(0xFF2E7D32),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Handled',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF2E7D32),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

