import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../../core/routing/app_routes.dart';
import '../../../../../core/widgets/customer_scaffold.dart';

class CustomerNotificationsScreen extends ConsumerStatefulWidget {
  const CustomerNotificationsScreen({super.key});

  @override
  ConsumerState<CustomerNotificationsScreen> createState() =>
      _CustomerNotificationsScreenState();
}

class _CustomerNotificationsScreenState
    extends ConsumerState<CustomerNotificationsScreen> {
  static const Color _darkBrown = Color(0xFF3D2314);
  static const Color _mediumBrown = Color(0xFF5A3E2B);
  static const Color _subText = Color(0xFF6E5647);
  static const Color _goldAccent = Color(0xFFFFF3AB);
  static const Color _greenBadgeBg = Color(0xFFE8F5E9);
  static const Color _greenBadgeText = Color(0xFF2E7D32);
  static const Color _amberBadgeBg = Color(0xFFFFF8E1);
  static const Color _amberBadgeText = Color(0xFFB45309);

  String _filterCategory = 'All';
  bool _isOnline = true;
  bool _isSyncing = false;

  final List<Map<String, dynamic>> _notifications = [
    {
      'id': 'notif-1',
      'category': 'Deliveries',
      'title': 'Morning Milk Dropped at Gate',
      'body':
          '1.5 Liters Cow Milk was placed in your wire doorstep basket by Murugan.',
      'time': 'Today, 06:15 AM',
      'isRead': false,
      'icon': Icons.water_drop_rounded,
      'badgeColor': _greenBadgeBg,
      'textColor': _greenBadgeText,
      'route': AppRoutes.customerMilkCard,
      'actionLabel': 'View Milk Card',
    },
    {
      'id': 'notif-2',
      'category': 'Adjustments',
      'title': 'Extra Milk Request Approved',
      'body':
          'Your request for +1.0L extra cow milk for tomorrow morning has been confirmed by Sri Krishna Dairy.',
      'time': 'Yesterday, 08:30 PM',
      'isRead': false,
      'icon': Icons.tune_rounded,
      'badgeColor': _goldAccent,
      'textColor': _darkBrown,
      'route': AppRoutes.customerRequests,
      'actionLabel': 'Open Requests',
    },
    {
      'id': 'notif-3',
      'category': 'Bills',
      'title': 'October Monthly Bill Published',
      'body':
          'Your consumption statement for October (â‚¹1,240 due) is ready. You can tap to pay directly via zero-commission UPI.',
      'time': '20 Oct 2026',
      'isRead': true,
      'icon': Icons.receipt_long_rounded,
      'badgeColor': _amberBadgeBg,
      'textColor': _amberBadgeText,
      'route': AppRoutes.customerBills,
      'actionLabel': 'Go to Bills',
    },
    {
      'id': 'notif-4',
      'category': 'Adjustments',
      'title': 'Vacation Delivery Pause Scheduled',
      'body':
          'Delivery paused for 4 days (28 Oct â€“ 31 Oct). Morning deliveries will auto-resume on 1st Nov.',
      'time': '18 Oct 2026',
      'isRead': true,
      'icon': Icons.beach_access_rounded,
      'badgeColor': _amberBadgeBg,
      'textColor': _amberBadgeText,
      'route': AppRoutes.customerRequests,
      'actionLabel': 'Manage Pause',
    },
    {
      'id': 'notif-5',
      'category': 'Deliveries',
      'title': 'Empty Bottles Picked Up',
      'body':
          'Murugan returned 2 glass milk bottles from your doorstep during the morning route.',
      'time': '16 Oct 2026',
      'isRead': true,
      'icon': Icons.recycling_rounded,
      'badgeColor': _greenBadgeBg,
      'textColor': _greenBadgeText,
      'route': AppRoutes.customerMilkCard,
      'actionLabel': 'View Milk Card',
    },
  ];

  Future<void> _refreshAndSync() async {
    HapticFeedback.lightImpact();
    setState(() => _isSyncing = true);
    await Future.delayed(const Duration(milliseconds: 600));
    if (mounted) {
      setState(() {
        _isSyncing = false;
        _isOnline = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Synced live updates from Sri Krishna Dairy!',
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.w600,
              color: _goldAccent,
            ),
          ),
          backgroundColor: _darkBrown,
        ),
      );
    }
  }

  void _markAllAsRead() {
    HapticFeedback.lightImpact();
    setState(() {
      for (final n in _notifications) {
        n['isRead'] = true;
      }
    });
  }

  String _routeForCategory(String category) {
    switch (category) {
      case 'Deliveries':
        return AppRoutes.customerMilkCard;
      case 'Adjustments':
        return AppRoutes.customerRequests;
      case 'Bills':
        return AppRoutes.customerBills;
      default:
        return AppRoutes.customerHome;
    }
  }

  void _showNotificationDetailDialog(Map<String, dynamic> notif) {
    final category = notif['category'] as String;
    final route = (notif['route'] as String?) ?? _routeForCategory(category);
    final actionLabel = (notif['actionLabel'] as String?) ?? 'Open Page';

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
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: _goldAccent,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: _darkBrown.withValues(alpha: 0.28),
                          width: 1.1,
                        ),
                      ),
                      child: Icon(
                        notif['icon'] as IconData,
                        color: _darkBrown,
                        size: 21,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFAF6EE),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: const Color(0xFFE8DFC8),
                              ),
                            ),
                            child: Text(
                              category,
                              style: GoogleFonts.outfit(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: _darkBrown,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            notif['time'] as String,
                            style: GoogleFonts.outfit(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: _subText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: _subText,
                        size: 20,
                      ),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                      tooltip: 'Close',
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  notif['title'] as String,
                  style: GoogleFonts.fraunces(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: _darkBrown,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAF6EE),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFE8DFC8),
                    ),
                  ),
                  child: Text(
                    notif['body'] as String,
                    style: GoogleFonts.outfit(
                      fontSize: 13.5,
                      color: _mediumBrown,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    OutlinedButton(
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _darkBrown,
                        side: const BorderSide(color: Color(0xFFE2D4B3)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                      child: Text(
                        'Close',
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          Navigator.of(dialogContext).pop();
                          context.push(route);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _darkBrown,
                          foregroundColor: _goldAccent,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                        icon: const Icon(Icons.open_in_new_rounded, size: 16),
                        label: Text(
                          actionLabel,
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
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
    final filtered = _filterCategory == 'All'
        ? _notifications
        : _notifications
              .where((n) => n['category'] == _filterCategory)
              .toList();

    return CustomerScaffold(
      title: 'Alerts & Updates',
      transparentBackButton: true,
      titleWidget: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              'Delivery Alerts',
              style: GoogleFonts.fraunces(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: _darkBrown,
              ),
              maxLines: 1,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _isOnline
                      ? const Color(0xFF2E7D32)
                      : const Color(0xFFB45309),
                ),
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  _isOnline ? 'Live auto-synced' : 'Offline cached',
                  style: GoogleFonts.outfit(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: _subText,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: 'Sync Latest Alerts',
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          icon: _isSyncing
              ? const SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: _darkBrown,
                  ),
                )
              : const Icon(Icons.sync_rounded, color: _darkBrown, size: 20),
          onPressed: _isSyncing ? null : _refreshAndSync,
        ),
        const SizedBox(width: 4),
        InkWell(
          onTap: _markAllAsRead,
          borderRadius: BorderRadius.circular(10),
          splashColor: _darkBrown.withValues(alpha: 0.08),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: _darkBrown.withValues(alpha: 0.45),
                width: 1.1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.done_all_rounded, size: 13, color: _darkBrown),
                const SizedBox(width: 4),
                Text(
                  'Read All',
                  style: GoogleFonts.outfit(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: _darkBrown,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // â”€â”€ 1. Category Filter Pills â”€â”€
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  _buildFilterPill('All', _notifications.length),
                  _buildFilterPill(
                    'Deliveries',
                    _notifications
                        .where((n) => n['category'] == 'Deliveries')
                        .length,
                  ),
                  _buildFilterPill(
                    'Adjustments',
                    _notifications
                        .where((n) => n['category'] == 'Adjustments')
                        .length,
                  ),
                  _buildFilterPill(
                    'Bills',
                    _notifications
                        .where((n) => n['category'] == 'Bills')
                        .length,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // â”€â”€ 2. Alerts Card List â”€â”€
            if (filtered.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Column(
                    children: [
                      Icon(
                        Icons.notifications_none_rounded,
                        size: 44,
                        color: _subText.withValues(alpha: 0.4),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'No alerts in this category',
                        style: GoogleFonts.fraunces(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: _darkBrown,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'All caught up with your deliveries and bills!',
                        style: GoogleFonts.outfit(
                          fontSize: 11.5,
                          color: _subText,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: filtered.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, idx) {
                  final notif = filtered[idx];
                  final isRead = notif['isRead'] as bool;

                  return InkWell(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      setState(() => notif['isRead'] = true);
                      _showNotificationDetailDialog(notif);
                    },
                    borderRadius: BorderRadius.circular(15),
                    splashColor: _darkBrown.withValues(alpha: 0.08),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 11,
                      ),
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
                        color: isRead
                            ? const Color(0xEAFFFBEA)
                            : null,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: isRead
                              ? const Color(0xFFE8DFC8)
                              : _darkBrown.withValues(alpha: 0.42),
                          width: isRead ? 1.0 : 1.35,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _darkBrown.withValues(
                              alpha: isRead ? 0.03 : 0.06,
                            ),
                            blurRadius: isRead ? 6 : 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: isRead
                                  ? const Color(0xFFFAF6EE)
                                  : _goldAccent,
                              borderRadius: BorderRadius.circular(11),
                              border: Border.all(
                                color: isRead
                                    ? const Color(0xFFE8DFC8)
                                    : _darkBrown.withValues(alpha: 0.28),
                                width: 1.0,
                              ),
                            ),
                            child: Icon(
                              notif['icon'] as IconData,
                              color: _darkBrown,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        notif['title'] as String,
                                        style: GoogleFonts.fraunces(
                                          fontSize: 13,
                                          fontWeight: isRead
                                              ? FontWeight.w600
                                              : FontWeight.w700,
                                          color: _darkBrown,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (!isRead) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        width: 7,
                                        height: 7,
                                        decoration: const BoxDecoration(
                                          color: _darkBrown,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(width: 4),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      size: 17,
                                      color: _subText.withValues(alpha: 0.7),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  notif['body'] as String,
                                  style: GoogleFonts.outfit(
                                    fontSize: 11.5,
                                    color: _mediumBrown,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 5),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        notif['time'] as String,
                                        style: GoogleFonts.outfit(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w500,
                                          color: _subText,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 1.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFAF6EE),
                                        borderRadius: BorderRadius.circular(7),
                                        border: Border.all(
                                          color: const Color(0xFFE8DFC8),
                                        ),
                                      ),
                                      child: Text(
                                        notif['category'] as String,
                                        style: GoogleFonts.outfit(
                                          fontSize: 9,
                                          fontWeight: FontWeight.w700,
                                          color: _darkBrown,
                                        ),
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
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterPill(String category, int count) {
    final isSelected = _filterCategory == category;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _filterCategory = category);
        },
        borderRadius: BorderRadius.circular(20),
        splashColor: _darkBrown.withValues(alpha: 0.08),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: isSelected
                ? _darkBrown
                : const Color(0xFFFAF4E4).withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected ? _darkBrown : const Color(0xFFE2D4B3),
              width: isSelected ? 1.3 : 1.0,
            ),
          ),
          child: Text(
            '$category ($count)',
            style: GoogleFonts.outfit(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
              color: isSelected ? _goldAccent : _darkBrown,
            ),
          ),
        ),
      ),
    );
  }
}
