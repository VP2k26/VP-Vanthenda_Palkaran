import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

// â”€â”€ Auth Cluster â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
import '../../core/auth/user_role.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/auth/presentation/screens/language_selection_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/signup_screen.dart';

// â”€â”€ Manager / Admin Portal Cluster â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
import '../../features/manager_portal/presentation/screens/dashboard/dashboard_screen.dart';
import '../../features/manager_portal/presentation/screens/catalog_setup/vendor_setup_screen.dart';
import '../../features/manager_portal/presentation/screens/customers/customers_list_screen.dart';
import '../../features/manager_portal/presentation/screens/customers/customer_profile_screen.dart';
import '../../features/manager_portal/data/repositories/customer_repository.dart';
import '../../core/database/mock_data.dart';
import '../../features/manager_portal/presentation/screens/billing/billing_dashboard_screen.dart';
import '../../features/manager_portal/presentation/screens/billing/payments_screen.dart';
import '../../features/manager_portal/presentation/screens/customers/vacation_mode_screen.dart';
import '../../features/manager_portal/presentation/screens/customers/emergency_requests_screen.dart';
import '../../features/manager_portal/presentation/screens/dashboard/manager_notifications_screen.dart';
import '../../features/manager_portal/presentation/screens/catalog_setup/settings_screen.dart';
import '../../features/manager_portal/presentation/screens/catalog_setup/milk_types_screen.dart';
import '../../features/manager_portal/presentation/screens/insights/analytics_screen.dart';
import '../../features/manager_portal/presentation/screens/insights/demand_forecast_screen.dart';
import '../../features/manager_portal/presentation/screens/insights/ai_assistant_screen.dart';
import '../../features/manager_portal/presentation/screens/staff/staff_list_screen.dart';

// â”€â”€ Vendor / Delivery Portal Cluster â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
import '../../features/vendor_portal/presentation/screens/delivery_routes_screen.dart';
import '../../features/vendor_portal/presentation/screens/delivery_tracker_screen.dart';
import '../../features/vendor_portal/presentation/screens/staff_notifications_screen.dart';
import '../../features/vendor_portal/presentation/screens/staff_portal_shell.dart';

// â”€â”€ Customer Portal Cluster â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
import '../../features/customer_portal/presentation/screens/home/customer_home_screen.dart';
import '../../features/customer_portal/presentation/screens/milk_card/customer_milk_card_screen.dart';
import '../../features/customer_portal/presentation/screens/billing/customer_bills_screen.dart';
import '../../features/customer_portal/presentation/screens/profile_settings/customer_profile_screen.dart';
import '../../features/customer_portal/presentation/screens/profile_settings/customer_settings_screen.dart';
import '../../features/customer_portal/presentation/screens/profile_settings/customer_vendor_select_screen.dart';
import '../../features/customer_portal/presentation/screens/milk_card/customer_requests_screen.dart';
import '../../features/customer_portal/presentation/screens/home/customer_notifications_screen.dart';

import '../transitions/transitions.dart';
import '../widgets/app_bottom_navigation.dart';
import 'app_routes.dart';

/// Helper for silky-smooth dissolve & subtle glide transitions
CustomTransitionPage<void> _buildSmoothDissolvePage({
  required GoRouterState state,
  required Widget child,
}) {
  return AppPageTransitions.slideAndFade<void>(
    state: state,
    child: child,
  );
}

int _calculateNavIndex(String location) {
  if (location.startsWith(AppRoutes.delivery)) {
    return 1;
  }
  if (location.startsWith(AppRoutes.customers) ||
      location.startsWith(AppRoutes.milkCard)) {
    return 2;
  }
  if (location.startsWith(AppRoutes.settings)) {
    return 3;
  }
  return 0; // Default to Dashboard (Home)
}

const Set<String> _protectedManagerRoutes = {
  AppRoutes.dashboard,
  AppRoutes.customers,
  AppRoutes.customerProfile,
  AppRoutes.milkCard,
  AppRoutes.billing,
  AppRoutes.payments,
  AppRoutes.settings,
  AppRoutes.vacation,
  AppRoutes.emergency,
  AppRoutes.managerNotifications,
  AppRoutes.milkTypes,
  AppRoutes.delivery,
  AppRoutes.analytics,
  AppRoutes.staff,
  AppRoutes.demandForecast,
  AppRoutes.aiAssistant,
};

const Set<String> _protectedStaffRoutes = {
  AppRoutes.staffHome,
  AppRoutes.staffNotifications,
  AppRoutes.deliveryTracker,
};

const Set<String> _protectedCustomerRoutes = {
  AppRoutes.customerHome,
  AppRoutes.customerMilkCard,
  AppRoutes.customerBills,
  AppRoutes.customerProfileUser,
  AppRoutes.customerSettings,
  AppRoutes.customerSelectVendor,
  AppRoutes.customerRequests,
  AppRoutes.customerNotifications,
};

class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen<AuthSessionStatus>(
      authSessionStatusProvider,
      (_, __) => notifyListeners(),
    );
    ref.listen<UserRole>(
      activeUserRoleProvider,
      (_, __) => notifyListeners(),
    );
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    debugLogDiagnostics: false,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final isManagerRoute = _protectedManagerRoutes.contains(loc);
      final isStaffRoute = _protectedStaffRoutes.contains(loc);
      final isCustomerRoute = _protectedCustomerRoutes.contains(loc);
      final isProtected = isManagerRoute || isStaffRoute || isCustomerRoute;

      if (!isProtected) return null;

      bool isLoggedIn = false;
      try {
        isLoggedIn = ref.read(authRepositoryProvider).isAuthenticated;
      } catch (_) {
        isLoggedIn = false;
      }

      final sessionStatus = ref.read(authSessionStatusProvider);
      if (!isLoggedIn ||
          sessionStatus == AuthSessionStatus.reauthenticationRequired ||
          sessionStatus == AuthSessionStatus.unauthenticated) {
        return AppRoutes.login;
      }

      final role = ref.read(activeUserRoleProvider);
      if (role == UserRole.customer && (isManagerRoute || isStaffRoute)) {
        return AppRoutes.customerHome;
      }
      if (role == UserRole.staff && (isManagerRoute || isCustomerRoute)) {
        return AppRoutes.staffHome;
      }
      if ((role == UserRole.manager || role == UserRole.vendor) &&
          (isStaffRoute || isCustomerRoute)) {
        return AppRoutes.dashboard;
      }
      return null;
    },
    routes: [
      // â”€â”€ Auth â”€â”€
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.language,
        pageBuilder: (context, state) => _buildSmoothDissolvePage(
          state: state,
          child: const LanguageSelectionScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.login,
        pageBuilder: (context, state) =>
            _buildSmoothDissolvePage(state: state, child: const LoginScreen()),
      ),
      GoRoute(
        path: AppRoutes.signup,
        pageBuilder: (context, state) =>
            _buildSmoothDissolvePage(state: state, child: const SignupScreen()),
      ),

      // â”€â”€ Manager Setup â”€â”€
      GoRoute(
        path: AppRoutes.setupProfile,
        pageBuilder: (context, state) => _buildSmoothDissolvePage(
          state: state,
          child: const VendorSetupScreen(),
        ),
      ),

      // â”€â”€ Main Persistent Bottom Nav Shell â”€â”€
      ShellRoute(
        builder: (context, state, child) {
          final navIndex = _calculateNavIndex(state.matchedLocation);
          return Scaffold(
            backgroundColor: const Color(0xFFFAF6EE),
            extendBody: false,
            body: child,
            bottomNavigationBar: AppBottomNavigation(currentIndex: navIndex),
          );
        },
        routes: [
          GoRoute(
            path: AppRoutes.dashboard,
            pageBuilder: (context, state) => _buildSmoothDissolvePage(
              state: state,
              child: const DashboardScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.delivery,
            pageBuilder: (context, state) => _buildSmoothDissolvePage(
              state: state,
              child: const DeliveryRoutesScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.customers,
            pageBuilder: (context, state) => _buildSmoothDissolvePage(
              state: state,
              child: const CustomersListScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.milkCard,
            pageBuilder: (context, state) => _buildSmoothDissolvePage(
              state: state,
              child: const CustomersListScreen(),
            ),
          ),
          GoRoute(
            path: AppRoutes.settings,
            pageBuilder: (context, state) => _buildSmoothDissolvePage(
              state: state,
              child: const SettingsScreen(),
            ),
          ),
        ],
      ),

      // â”€â”€ Manager Secondary / Sub-Screens (Outside Shell with full height & back navigation) â”€â”€
      GoRoute(
        path: AppRoutes.staff,
        pageBuilder: (context, state) => _buildSmoothDissolvePage(
          state: state,
          child: const StaffListScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.customerProfile,
        pageBuilder: (context, state) {
          final customer =
              state.extra as CustomerModel? ?? MockDataStore.customers.first;
          return _buildSmoothDissolvePage(
            state: state,
            child: ManagerCustomerProfileScreen(customer: customer),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.billing,
        pageBuilder: (context, state) => _buildSmoothDissolvePage(
          state: state,
          child: const BillingDashboardScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.payments,
        pageBuilder: (context, state) => _buildSmoothDissolvePage(
          state: state,
          child: const PaymentsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.vacation,
        pageBuilder: (context, state) => _buildSmoothDissolvePage(
          state: state,
          child: const VacationModeScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.emergency,
        pageBuilder: (context, state) => _buildSmoothDissolvePage(
          state: state,
          child: const EmergencyRequestsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.managerNotifications,
        pageBuilder: (context, state) => _buildSmoothDissolvePage(
          state: state,
          child: const ManagerNotificationsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.milkTypes,
        pageBuilder: (context, state) => _buildSmoothDissolvePage(
          state: state,
          child: const MilkTypesScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.analytics,
        pageBuilder: (context, state) => _buildSmoothDissolvePage(
          state: state,
          child: const AnalyticsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.demandForecast,
        pageBuilder: (context, state) => _buildSmoothDissolvePage(
          state: state,
          child: const DemandForecastScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.aiAssistant,
        pageBuilder: (context, state) => _buildSmoothDissolvePage(
          state: state,
          child: const AiAssistantScreen(),
        ),
      ),

      // â”€â”€ Vendor / Delivery Portal Sub-screens â”€â”€
      GoRoute(
        path: AppRoutes.deliveryTracker,
        pageBuilder: (context, state) => _buildSmoothDissolvePage(
          state: state,
          child: const DeliveryTrackerScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.staffHome,
        pageBuilder: (context, state) => _buildSmoothDissolvePage(
          state: state,
          child: const StaffPortalShell(),
        ),
      ),
      GoRoute(
        path: AppRoutes.staffNotifications,
        pageBuilder: (context, state) => _buildSmoothDissolvePage(
          state: state,
          child: const StaffNotificationsScreen(),
        ),
      ),

      // â”€â”€ Customer Portal â”€â”€
      GoRoute(
        path: AppRoutes.customerHome,
        pageBuilder: (context, state) => _buildSmoothDissolvePage(
          state: state,
          child: const CustomerHomeScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.customerMilkCard,
        pageBuilder: (context, state) => _buildSmoothDissolvePage(
          state: state,
          child: const CustomerMilkCardScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.customerBills,
        pageBuilder: (context, state) => _buildSmoothDissolvePage(
          state: state,
          child: const CustomerBillsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.customerProfileUser,
        pageBuilder: (context, state) => _buildSmoothDissolvePage(
          state: state,
          child: const CustomerProfileScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.customerSettings,
        pageBuilder: (context, state) => _buildSmoothDissolvePage(
          state: state,
          child: const CustomerSettingsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.customerSelectVendor,
        pageBuilder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final isSwitching = extra?['isSwitching'] == true;
          return _buildSmoothDissolvePage(
            state: state,
            child: CustomerVendorSelectScreen(isSwitching: isSwitching),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.customerRequests,
        pageBuilder: (context, state) => _buildSmoothDissolvePage(
          state: state,
          child: const CustomerRequestsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.customerNotifications,
        pageBuilder: (context, state) => _buildSmoothDissolvePage(
          state: state,
          child: const CustomerNotificationsScreen(),
        ),
      ),
    ],
  );
});
