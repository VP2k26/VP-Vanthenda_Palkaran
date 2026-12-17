import 'package:supabase_flutter/supabase_flutter.dart';
import '../auth/user_role.dart';

class SupabaseService {
  SupabaseService._();

  static bool get isInitialized {
    try {
      Supabase.instance.client;
      return true;
    } catch (_) {
      return false;
    }
  }

  static SupabaseClient get client => Supabase.instance.client;
  static GoTrueClient get auth => Supabase.instance.client.auth;

  static String? get currentUserId =>
      isInitialized ? auth.currentUser?.id : null;
  static bool get isAuthenticated =>
      isInitialized && auth.currentUser != null;

  /// Detects the authenticated user's role via user metadata or Supabase RPC.
  /// Returns [UserRole.unknown] if the user has no role yet or if offline.
  static Future<UserRole> getUserRole({
    Duration timeout = const Duration(seconds: 4),
  }) async {
    if (!isAuthenticated) return UserRole.unknown;

    // First check locally persisted user metadata (never blocks on network)
    final metadata = auth.currentUser?.userMetadata;
    if (metadata != null && metadata.containsKey('role')) {
      final roleStr = metadata['role'] as String?;
      switch (roleStr) {
        case 'manager':
        case 'admin':
        case 'vendor_admin':
          return UserRole.manager;
        case 'vendor':
        case 'staff':
          return UserRole.vendor;
        case 'customer':
          return UserRole.customer;
      }
    }

    try {
      final dynamic result = await client.rpc('get_user_role').timeout(timeout);
      switch (result as String?) {
        case 'manager':
        case 'admin':
        case 'vendor_admin':
          return UserRole.manager;
        case 'vendor':
        case 'staff':
          return UserRole.vendor;
        case 'customer':
          return UserRole.customer;
        default:
          return UserRole.unknown;
      }
    } catch (_) {
      return UserRole.unknown;
    }
  }
}
