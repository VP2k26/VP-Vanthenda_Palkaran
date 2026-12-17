import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/mock_data.dart';
import '../../../vendor_portal/data/repositories/delivery_repository.dart';
import '../../data/repositories/customer_repository.dart';

// Dashboard Stats Provider
final dashboardStatsProvider =
    FutureProvider<Map<String, dynamic>>((ref) async {
  final deliveryRepo = ref.read(deliveryRepositoryProvider);
  return deliveryRepo.fetchDashboardStats();
});

// Active Customers Count Provider
final activeCustomerCountProvider = FutureProvider<int>((ref) async {
  final customerRepo = ref.read(customerRepositoryProvider);
  final customers = await customerRepo.fetchCustomers();
  return customers.length;
});

// Customer ID -> Name map for Dashboard delivery rows
final dashboardCustomerNamesProvider =
    FutureProvider<Map<String, String>>((ref) async {
  final customerRepo = ref.read(customerRepositoryProvider);
  final customers = await customerRepo.fetchCustomers();
  return {for (final c in customers) c.id: c.name};
});

// Milk Type ID -> Display Name map for Dashboard delivery rows
final dashboardMilkTypeNamesProvider = Provider<Map<String, String>>((ref) {
  return {for (final m in MockDataStore.milkTypes) m.id: m.name};
});

// Today's Deliveries List Provider
final todaysDeliveriesProvider =
    FutureProvider<List<DeliveryModel>>((ref) async {
  final deliveryRepo = ref.read(deliveryRepositoryProvider);
  return deliveryRepo.fetchTodaysDeliveries();
});

// Vendor Info Provider (simple placeholder)
final vendorInfoProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  return {'name': 'Vanthenda Paalkaran'};
});
