import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../../core/routing/app_routes.dart';
import '../../../../../core/widgets/manager_scaffold.dart';

class ManagerNotificationsScreen extends ConsumerStatefulWidget {
  const ManagerNotificationsScreen({super.key});

  @override
  ConsumerState<ManagerNotificationsScreen> createState() =>
      _ManagerNotificationsScreenState();
}

class _ManagerNotificationsScreenState
    extends ConsumerState<ManagerNotificationsScreen> {
  static const Color _surface = Color(0xEAFFFBEA);
  static const Color _darkBrown = Color(0xFF3D2314);
  static const Color _mediumBrown = Color(0xFF5A3E2B);
  static const Color _subText = Color(0xFF6E5647);
  static const Color _border = Color(0xFFE8DFC8);
  static const Color _goldAccent = Color(0xFFFFF3AB);

  String _filterCategory = 'All';

  final List<Map<String, dynamic>> _notifications = [
    {
      'id': 'mgr-notif-1',
      'category': 'Requests',
      'title': 'Emergency Extra Milk Request',
      'body':
          'Ramesh K. (Route 2: North Mada St) requested +2.0L Cow Milk for tomorrow morning dispatch.',
      'time': '10 mins ago',
      'isRead': false,
      'icon': Icons.bolt_rounded,
      'badgeBg': const Color(0xFFFFEBEE),
      'badgeText': const Color(0xFFC62828),
      'route': AppRoutes.emergency,
      'actionLabel': 'Review Request',
    },
    {
      'id': 'mgr-notif-2',
      'category': 'Payments',
      'title': 'UPI Bill Payment Received',
      'body':
          'Karthik R. paid â‚¹1,240.00 for October doorstep delivery ledger via PhonePe UPI.',
      'time': '35 mins ago',
      'isRead': false,
      'icon': Icons.currency_rupee_rounded,
      'badgeBg': const Color(0xFFE8F5E9),
      'badgeText': const Color(0xFF2E7D32),
      'route': AppRoutes.billing,
      'actionLabel': 'View Payments',
    },
    {
      'id': 'mgr-notif-3',
      'category': 'Pauses',
      'title': 'Vacation Delivery Pause',
      'body':
          'Priya S. requested pause for 4 days (28 Oct â€“ 31 Oct) on Anna Nagar East delivery loop.',
      'time': '2 hours ago',
      'isRead': false,
      'icon': Icons.beach_access_rounded,
      'badgeBg': const Color(0xFFFFF8E1),
      'badgeText': const Color(0xFFB45309),
      'route': AppRoutes.vacation,
      'actionLabel': 'Manage Vacation',
    },
    {
      'id': 'mgr-notif-4',
      'category': 'Routes',
      'title': 'Morning Route 1 Completed',
      'body':
          'Driver Murugan finished 45L / 45L deliveries for 32 customer households on time at 06:45 AM.',
      'time': 'Today, 06:50 AM',
      'isRead': true,
      'icon': Icons.local_shipping_rounded,
      'badgeBg': const Color(0xFFE0F2FE),
      'badgeText': const Color(0xFF0369A1),
      'route': AppRoutes.deliveryTracker,
      'actionLabel': 'Track Deliveries',
    },
    {
      'id': 'mgr-notif-5',
      'category': 'Requests',
      'title': 'New Customer Onboarded',
      'body':
          'Suresh M. joined on North Street route with a daily 1.5L Standard Cow Milk subscription.',
      'time': 'Yesterday, 07:15 PM',
      'isRead': true,
      'icon': Icons.person_add_alt_1_rounded,
      'badgeBg': const Color(0xFFF3E8FF),
      'badgeText': const Color(0xFF7E22CE),
      'route': AppRoutes.customers,
      'actionLabel': 'Open CRM Profile',
    },
    {
      'id': 'mgr-notif-6',
      'category': 'Stock',
      'title': 'Low Cold-Room Stock Alert',
      'body':
          'Evening Cow Milk inventory is down to 18L. Estimated evening route demand is 28L.',
      'time': 'Yesterday, 05:30 PM',
      'isRead': true,
      'icon': Icons.inventory_2_rounded,
      'badgeBg': const Color(0xFFFFE0B2),
      'badgeText': const Color(0xFFE65100),
      'route': AppRoutes.milkTypes,
      'actionLabel': 'Adjust Stock',
    },
  ];

  int get _unreadCount => _notifications.where((n) => !n['isRead']).length;

  List<Map<String, dynamic>> get _filteredNotifications {
    if (_filterCategory == 'All') return _notifications;
    return _notifications
        .where((n) => n['category'] == _filterCategory)
        .toList();
  }

  void _markAllAsRead() {
    HapticFeedback.lightImpact();
    setState(() {
      for (final n in _notifications) {
        n['isRead'] = true;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'All business notifications marked as read',
          style: GoogleFonts.outfit(color: Colors.white),
        ),
        backgroundColor: _darkBrown,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showNotificationDetail(Map<String, dynamic> notif) {
    HapticFeedback.selectionClick();
    setState(() => notif['isRead'] = true);

    showDialog<void>(
      context: context,
      barrierColor: _darkBrown.withValues(alpha: 0.42),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: const Color(0xEAFFFBEA),
          elevation: 8,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(
              color: _darkBrown.withValues(alpha: 0.28),
              width: 1.3,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top category pill & close button
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: (notif['badgeBg'] as Color? ?? _goldAccent),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        (notif['category'] as String).toUpperCase(),
                        style: GoogleFonts.outfit(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: notif['badgeText'] as Color? ?? _darkBrown,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      color: _subText,
                      onPressed: () => Navigator.of(dialogContext).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Title
                Text(
                  notif['title'] as String,
                  style: GoogleFonts.fraunces(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: _darkBrown,
                  ),
                ),
                const SizedBox(height: 4),

                // Timestamp
                Row(
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      size: 13,
                      color: _subText,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      notif['time'] as String,
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: _subText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Description Container
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAF6EE),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE8DFC8)),
                  ),
                  child: Text(
                    notif['body'] as String,
                    style: GoogleFonts.outfit(
                      fontSize: 13.5,
                      height: 1.45,
                      color: _darkBrown,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Action button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _darkBrown,
                      foregroundColor: const Color(0xFFFFFDF5),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    onPressed: () {
                      Navigator.of(dialogContext).pop();
                      final route = notif['route'] as String?;
                      if (route != null && route.isNotEmpty) {
                        context.push(route);
                      }
                    },
                    child: Text(
                      notif['actionLabel'] as String? ?? 'Open Details',
                      style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredNotifications;

    return ManagerScaffold(
      title: 'Notifications',
      subtitle: 'Live business alerts & customer updates',
      titleIcon: Icons.notifications_active_rounded,
      actions: [
        if (_unreadCount > 0)
          TextButton(
            onPressed: _markAllAsRead,
            child: Text(
              'Read all',
              style: GoogleFonts.outfit(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: _darkBrown,
              ),
            ),
          ),
      ],
      body: Column(
        children: [
          const SizedBox(height: 8),

          // â”€â”€ Category Filter Pills â”€â”€
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _buildFilterChip('All', _notifications.length),
                _buildFilterChip(
                  'Requests',
                  _notifications.where((n) => n['category'] == 'Requests').length,
                ),
                _buildFilterChip(
                  'Payments',
                  _notifications.where((n) => n['category'] == 'Payments').length,
                ),
                _buildFilterChip(
                  'Pauses',
                  _notifications.where((n) => n['category'] == 'Pauses').length,
                ),
                _buildFilterChip(
                  'Routes',
                  _notifications.where((n) => n['category'] == 'Routes').length,
                ),
                _buildFilterChip(
                  'Stock',
                  _notifications.where((n) => n['category'] == 'Stock').length,
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // â”€â”€ Notifications List â”€â”€
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.notifications_none_rounded,
                          size: 48,
                          color: _subText.withValues(alpha: 0.5),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No notifications in this category',
                          style: GoogleFonts.outfit(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: _darkBrown,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final notif = filtered[index];
                      final bool isRead = notif['isRead'] as bool;

                      return GestureDetector(
                        onTap: () => _showNotificationDetail(notif),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            gradient: isRead
                                ? null
                                : const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xFFFFF8E3),
                                      Color(0xEAFFFBEA),
                                    ],
                                  ),
                            color: isRead ? _surface : null,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isRead
                                  ? _border
                                  : _darkBrown.withValues(alpha: 0.35),
                              width: isRead ? 1.0 : 1.3,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: _darkBrown.withValues(
                                  alpha: isRead ? 0.04 : 0.08,
                                ),
                                blurRadius: isRead ? 6 : 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Category Icon Avatar
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: notif['badgeBg'] as Color? ?? _goldAccent,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  notif['icon'] as IconData? ?? Icons.notifications_rounded,
                                  size: 20,
                                  color: notif['badgeText'] as Color? ?? _darkBrown,
                                ),
                              ),
                              const SizedBox(width: 12),

                              // Text Content
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            notif['title'] as String,
                                            style: GoogleFonts.outfit(
                                              fontSize: 14,
                                              fontWeight: isRead
                                                  ? FontWeight.w600
                                                  : FontWeight.w700,
                                              color: _darkBrown,
                                            ),
                                          ),
                                        ),
                                        if (!isRead) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            width: 7,
                                            height: 7,
                                            decoration: const BoxDecoration(
                                              color: Color(0xFFD32F2F),
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      notif['body'] as String,
                                      style: GoogleFonts.outfit(
                                        fontSize: 12,
                                        color: _subText,
                                        height: 1.35,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          notif['time'] as String,
                                          style: GoogleFonts.outfit(
                                            fontSize: 11,
                                            color: _subText.withValues(alpha: 0.8),
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        Text(
                                          notif['actionLabel'] as String,
                                          style: GoogleFonts.outfit(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: _darkBrown,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String category, int count) {
    final isSelected = _filterCategory == category;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _filterCategory = category);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: isSelected ? _darkBrown : _surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected ? _darkBrown : _border,
              width: 1.1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                category,
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? const Color(0xFFFFF3AB) : _darkBrown,
                ),
              ),
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.white.withValues(alpha: 0.18)
                      : _darkBrown.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: GoogleFonts.outfit(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? Colors.white : _darkBrown,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
