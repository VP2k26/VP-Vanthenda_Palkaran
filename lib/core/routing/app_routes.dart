class AppRoutes {
  AppRoutes._();

  // ── Auth ──
  static const String splash = '/';
  static const String language = '/language';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String setupProfile = '/setup-profile';

  // ── Vendor ──
  static const String dashboard = '/dashboard';
  static const String customers = '/customers';
  static const String customerProfile = '/customer-profile';
  static const String milkCard = '/milk-card';
  static const String billing = '/billing';
  static const String payments = '/payments';
  static const String settings = '/settings';
  static const String vacation = '/vacation';
  static const String emergency = '/emergency';
  static const String managerNotifications = '/manager-notifications';
  static const String milkTypes = '/milk-types';
  static const String delivery = '/delivery';
  static const String deliveryTracker = '/delivery-tracker';
  static const String analytics = '/analytics';
  static const String staff = '/staff';
  static const String demandForecast = '/demand-forecast';
  static const String aiAssistant = '/ai-assistant';

  // ── Customer Portal ──
  static const String customerHome = '/customer-home';
  static const String customerMilkCard = '/customer-milk-card';
  static const String customerBills = '/customer-bills';
  static const String customerProfileUser = '/customer-profile-user';
  static const String customerSettings = '/customer-settings';
  static const String customerSelectVendor = '/customer-select-vendor';
  static const String customerRequests = '/customer-requests';
  static const String customerNotifications = '/customer-notifications';

  // ── Staff Portal ──
  static const String staffHome = '/staff-home';
  static const String staffNotifications = '/staff-notifications';
}
