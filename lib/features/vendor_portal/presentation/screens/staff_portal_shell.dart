import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/dairy_design_tokens.dart';
import '../../../../core/transitions/animated_bottom_bar.dart';
import '../../../../core/widgets/app_bottom_navigation.dart';
import 'delivery_tracker_screen.dart';
import 'staff_dashboard_screen.dart';
import 'staff_home_screen.dart';
import 'staff_profile_screen.dart';

/// Persistent 4-tab Staff Portal Shell: Home | Route | History | Profile.
/// Uses the shared [AppBottomNavigation] matching the Manager Portal.
class StaffPortalShell extends StatefulWidget {
  final int initialIndex;

  const StaffPortalShell({super.key, this.initialIndex = 0});

  @override
  State<StaffPortalShell> createState() => _StaffPortalShellState();
}

class _StaffPortalShellState extends State<StaffPortalShell> {
  late int _currentIndex;

  static const List<AppNavDestination> _staffDestinations = [
    AppNavDestination(
      route: AppRoutes.staffHome,
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: 'Home',
    ),
    AppNavDestination(
      route: AppRoutes.staffHome,
      icon: Icons.local_shipping_outlined,
      activeIcon: Icons.local_shipping_rounded,
      label: 'Route',
    ),
    AppNavDestination(
      route: AppRoutes.deliveryTracker,
      icon: Icons.history_rounded,
      activeIcon: Icons.history_rounded,
      label: 'History',
    ),
    AppNavDestination(
      route: AppRoutes.staffHome,
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      label: 'Profile',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  void _selectTab(int index) {
    if (_currentIndex == index) return;
    HapticFeedback.selectionClick();
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DairyColors.sheetBackground,
      extendBody: false,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          StaffDashboardScreen(onOpenRoute: () => _selectTab(1)),
          StaffHomeScreen(
            onReturnToDashboard: () => _selectTab(0),
            onViewHistory: () => _selectTab(2),
          ),
          const DeliveryTrackerScreen(showBackButton: false),
          const StaffProfileScreen(),
        ],
      ),
      bottomNavigationBar: AnimatedBottomBar(
        currentIndex: _currentIndex,
        items: _staffDestinations,
        onDestinationSelected: _selectTab,
      ),
    );
  }
}
