import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../routing/app_routes.dart';
import '../theme/dairy_design_tokens.dart';

class AppNavDestination {
  final String route;
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const AppNavDestination({
    required this.route,
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

/// Minimal Material 3-inspired bottom navigation bar.
/// Only the active destination receives a highlighted pill background.
class AppBottomNavigation extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int>? onDestinationSelected;
  final List<AppNavDestination> items;

  const AppBottomNavigation({
    super.key,
    required this.currentIndex,
    this.onDestinationSelected,
    this.items = destinations,
  });

  static const List<AppNavDestination> destinations = [
    AppNavDestination(
      route: AppRoutes.dashboard,
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      label: 'Home',
    ),
    AppNavDestination(
      route: AppRoutes.delivery,
      icon: Icons.local_shipping_outlined,
      activeIcon: Icons.local_shipping_rounded,
      label: 'Route',
    ),
    AppNavDestination(
      route: AppRoutes.customers,
      icon: Icons.people_outline_rounded,
      activeIcon: Icons.people_rounded,
      label: 'CRM',
    ),
    AppNavDestination(
      route: AppRoutes.settings,
      icon: Icons.tune_outlined,
      activeIcon: Icons.tune_rounded,
      label: 'Settings',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: DairyColors.surfaceSolid,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        border: Border(top: BorderSide(color: DairyColors.border, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 66,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: DairySpacing.sm),
            child: Row(
              children: List.generate(items.length, (index) {
                final item = items[index];
                final isSelected = currentIndex == index;

                return Expanded(
                  child: Semantics(
                    selected: isSelected,
                    button: true,
                    label: item.label,
                    child: InkWell(
                      onTap: () {
                        if (index == currentIndex) return;
                        HapticFeedback.selectionClick();
                        if (onDestinationSelected != null) {
                          onDestinationSelected!(index);
                        } else {
                          context.go(item.route);
                        }
                      },
                      borderRadius: BorderRadius.circular(
                        DairySpacing.controlRadius,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: DairySpacing.minTouchTarget,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? DairyColors.primary
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Icon(
                                item.icon,
                                size: 22,
                                color: isSelected
                                    ? Colors.white
                                    : DairyColors.primaryMedium,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: DairyTypography.body(
                                fontSize: 11.5,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSelected
                                    ? DairyColors.primary
                                    : DairyColors.primaryMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
