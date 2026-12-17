import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/supabase_service.dart';

class DairyVendorOption {
  final String id;
  final String code;
  final String dairyName;
  final String ownerName;
  final String area;
  final String phone;
  final String upiId;
  final double cowRate;
  final double buffaloRate;
  final String morningWindow;
  final String eveningWindow;
  final String assignedPaalkaran;
  final String paalkaranPhone;
  final bool isVerified;

  const DairyVendorOption({
    required this.id,
    required this.code,
    required this.dairyName,
    required this.ownerName,
    required this.area,
    required this.phone,
    required this.upiId,
    required this.cowRate,
    required this.buffaloRate,
    required this.morningWindow,
    required this.eveningWindow,
    required this.assignedPaalkaran,
    required this.paalkaranPhone,
    this.isVerified = true,
  });
}

const List<DairyVendorOption> kMockDairyVendors = [
  DairyVendorOption(
    id: 'vendor-skd-101',
    code: 'SKD-101',
    dairyName: 'Sri Krishna Dairy & Milk Supply',
    ownerName: 'Sundar Rajan',
    area: 'Triplicane • West Car St',
    phone: '+91 98765 43210',
    upiId: 'srikrishna.dairy@okaxis',
    cowRate: 54,
    buffaloRate: 68,
    morningWindow: '05:30 AM – 06:45 AM',
    eveningWindow: '05:00 PM – 06:15 PM',
    assignedPaalkaran: 'Murugan',
    paalkaranPhone: '+91 98401 23456',
  ),
  DairyVendorOption(
    id: 'vendor-aff-204',
    code: 'AFF-204',
    dairyName: 'Annai Farm Fresh Milk',
    ownerName: 'Selvamani K',
    area: 'Mylapore • Luz Corner',
    phone: '+91 98410 55432',
    upiId: 'annaifarm.milk@oksbi',
    cowRate: 56,
    buffaloRate: 70,
    morningWindow: '05:15 AM – 06:30 AM',
    eveningWindow: '04:45 PM – 06:00 PM',
    assignedPaalkaran: 'Kumar',
    paalkaranPhone: '+91 98402 67890',
  ),
  DairyVendorOption(
    id: 'vendor-kvd-309',
    code: 'KVD-309',
    dairyName: 'Kaveri Pure A2 Dairy',
    ownerName: 'Karthikeyan R',
    area: 'Royapettah • Peters Rd',
    phone: '+91 97908 11223',
    upiId: 'kaveri.a2dairy@okicici',
    cowRate: 60,
    buffaloRate: 72,
    morningWindow: '05:45 AM – 07:00 AM',
    eveningWindow: '05:15 PM – 06:30 PM',
    assignedPaalkaran: 'Senthil',
    paalkaranPhone: '+91 98403 44556',
  ),
  DairyVendorOption(
    id: 'vendor-gdm-415',
    code: 'GDM-415',
    dairyName: 'Gokulam Doorstep Milk',
    ownerName: 'Velmurugan S',
    area: 'T. Nagar • North Usman Rd',
    phone: '+91 94441 88776',
    upiId: 'gokulam.dairy@okhdfcbank',
    cowRate: 52,
    buffaloRate: 66,
    morningWindow: '05:30 AM – 06:45 AM',
    eveningWindow: '05:00 PM – 06:15 PM',
    assignedPaalkaran: 'Aravind',
    paalkaranPhone: '+91 98404 99887',
  ),
];

/// Fetches available vendors from Supabase when authenticated,
/// falling back cleanly to local mock dairy vendors.
final availableVendorsProvider =
    FutureProvider<List<DairyVendorOption>>((ref) async {
  try {
    final rows = await SupabaseService.client
        .from('vendors')
        .select('id, business_name, owner_name, address, phone, upi_id')
        .limit(30);
    final list = (rows as List).cast<Map<String, dynamic>>();
    if (list.isEmpty) return kMockDairyVendors;

    final remoteVendors = list.asMap().entries.map((entry) {
      final i = entry.key;
      final row = entry.value;
      final idStr = (row['id'] ?? 'v-$i').toString();
      final shortCode =
          'VND-${idStr.replaceAll('-', '').substring(0, idStr.length >= 4 ? 4 : idStr.length).toUpperCase()}';
      return DairyVendorOption(
        id: idStr,
        code: shortCode,
        dairyName:
            (row['business_name'] as String?) ?? 'Local Dairy Milk Supply',
        ownerName: (row['owner_name'] as String?) ?? 'Dairy Owner',
        area: (row['address'] as String?) ?? 'Local Delivery Route',
        phone: (row['phone'] as String?) ?? '+91 98765 43210',
        upiId: (row['upi_id'] as String?) ?? 'dairy@upi',
        cowRate: 54,
        buffaloRate: 68,
        morningWindow: '05:30 AM – 06:45 AM',
        eveningWindow: '05:00 PM – 06:15 PM',
        assignedPaalkaran: 'Assigned Paalkaran',
        paalkaranPhone: (row['phone'] as String?) ?? '+91 98765 43210',
      );
    }).toList();

    return [...remoteVendors, ...kMockDairyVendors];
  } catch (_) {
    return kMockDairyVendors;
  }
});

class CustomerSubscriptionState {
  final DairyVendorOption vendor;
  final String milkVariety;
  final double morningQty;
  final double eveningQty;
  final double pendingDues;
  final String status;
  final List<String> archivedVendorNames;

  const CustomerSubscriptionState({
    required this.vendor,
    this.milkVariety = 'Cow Milk',
    this.morningQty = 1.5,
    this.eveningQty = 0.0,
    this.pendingDues = 1240.0,
    this.status = 'Active',
    this.archivedVendorNames = const [],
  });

  double get totalDailyQty => morningQty + eveningQty;

  double get activeRate =>
      milkVariety.contains('Buffalo') ? vendor.buffaloRate : vendor.cowRate;

  CustomerSubscriptionState copyWith({
    DairyVendorOption? vendor,
    String? milkVariety,
    double? morningQty,
    double? eveningQty,
    double? pendingDues,
    String? status,
    List<String>? archivedVendorNames,
  }) {
    return CustomerSubscriptionState(
      vendor: vendor ?? this.vendor,
      milkVariety: milkVariety ?? this.milkVariety,
      morningQty: morningQty ?? this.morningQty,
      eveningQty: eveningQty ?? this.eveningQty,
      pendingDues: pendingDues ?? this.pendingDues,
      status: status ?? this.status,
      archivedVendorNames: archivedVendorNames ?? this.archivedVendorNames,
    );
  }
}

class CustomerSubscriptionNotifier
    extends Notifier<CustomerSubscriptionState> {
  @override
  CustomerSubscriptionState build() {
    return CustomerSubscriptionState(vendor: kMockDairyVendors.first);
  }

  /// Selects a vendor for a brand-new customer or switches mid-month
  /// while preserving historical vendor records in `archivedVendorNames`.
  Future<void> selectOrSwitchVendor({
    required DairyVendorOption vendor,
    required String milkVariety,
    required double morningQty,
    required double eveningQty,
    required bool isSwitching,
    bool joinedViaCode = false,
  }) async {
    final archived = isSwitching && state.vendor.id != vendor.id
        ? [...state.archivedVendorNames, state.vendor.dairyName]
        : state.archivedVendorNames;

    state = CustomerSubscriptionState(
      vendor: vendor,
      milkVariety: milkVariety,
      morningQty: morningQty,
      eveningQty: eveningQty,
      pendingDues: isSwitching && state.vendor.id != vendor.id
          ? 0.0
          : state.pendingDues,
      status: joinedViaCode || !isSwitching
          ? 'Active'
          : 'Pending Route Assignment',
      archivedVendorNames: archived,
    );

    // Best-effort sync to Supabase when a real vendor UUID & authenticated user exist
    final userId = SupabaseService.currentUserId;
    if (userId != null && !vendor.id.startsWith('vendor-')) {
      try {
        if (isSwitching) {
          await SupabaseService.client
              .from('customers')
              .update({'is_active': false})
              .eq('phone', userId);
        }
        await SupabaseService.client.from('customers').insert({
          'vendor_id': vendor.id,
          'name': 'Customer',
          'default_morning_qty': morningQty,
          'default_evening_qty': eveningQty,
          'is_active': true,
        });
      } catch (_) {
        // Keep local state working cleanly even offline/in demo mode
      }
    }
  }
}

final customerSubscriptionProvider = NotifierProvider<
    CustomerSubscriptionNotifier, CustomerSubscriptionState>(
  CustomerSubscriptionNotifier.new,
);

