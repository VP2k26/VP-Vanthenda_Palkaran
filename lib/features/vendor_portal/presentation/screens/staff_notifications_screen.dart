import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/dairy_design_tokens.dart';
import '../../../../core/widgets/gradient_background.dart';

class StaffNotificationItem {
  final String id;
  final String title;
  final String body;
  final String category; // 'Extra Milk' | 'Pause' | 'Route' | 'Sync'
  final String timeAgo;
  final bool isRead;

  const StaffNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.timeAgo,
    this.isRead = false,
  });

  StaffNotificationItem copyWith({bool? isRead}) => StaffNotificationItem(
        id: id,
        title: title,
        body: body,
        category: category,
        timeAgo: timeAgo,
        isRead: isRead ?? this.isRead,
      );
}

class StaffNotificationsScreen extends StatefulWidget {
  const StaffNotificationsScreen({super.key});

  @override
  State<StaffNotificationsScreen> createState() =>
      _StaffNotificationsScreenState();
}

class _StaffNotificationsScreenState extends State<StaffNotificationsScreen> {
  String _selectedCategory = 'All';

  List<StaffNotificationItem> _items = const [
    StaffNotificationItem(
      id: 'sn-1',
      title: 'Extra Milk Request · Priya Sharma',
      body: 'Added +1.0 L Pure Cow Milk for Morning shift (Door 14/B).',
      category: 'Extra Milk',
      timeAgo: '12m ago',
    ),
    StaffNotificationItem(
      id: 'sn-2',
      title: 'Vacation Pause · Anbu Selvan',
      body: 'Morning delivery paused until 5 Oct (Out of town).',
      category: 'Pause',
      timeAgo: '45m ago',
    ),
    StaffNotificationItem(
      id: 'sn-3',
      title: 'Route Sequence Updated',
      body: 'Manager assigned 2nd Cross Street Door 55 as Stop #5.',
      category: 'Route',
      timeAgo: '2h ago',
      isRead: true,
    ),
    StaffNotificationItem(
      id: 'sn-4',
      title: 'All Yesterday Records Synced',
      body: '8/8 deliveries from yesterday were uploaded to cloud.',
      category: 'Sync',
      timeAgo: 'Yesterday',
      isRead: true,
    ),
  ];

  static const List<String> _categories = [
    'All',
    'Extra Milk',
    'Pause',
    'Route',
    'Sync',
  ];

  @override
  Widget build(BuildContext context) {
    final unreadCount = _items.where((i) => !i.isRead).length;
    final filtered = _selectedCategory == 'All'
        ? _items
        : _items.where((i) => i.category == _selectedCategory).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GradientBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Compact Header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(
                  8,
                  DairySpacing.sm,
                  DairySpacing.screenMargin,
                  DairySpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: DairyColors.goldAccent.withValues(alpha: 0.45),
                  border: const Border(
                    bottom: BorderSide(color: DairyColors.border, width: 1),
                  ),
                ),
                child: Row(
                  children: [
                    IconButton(
                      constraints: const BoxConstraints(
                        minWidth: DairySpacing.minTouchTarget,
                        minHeight: DairySpacing.minTouchTarget,
                      ),
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: DairyColors.primary,
                      ),
                      onPressed: () => context.pop(),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Rider Alerts',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: DairyTypography.heading(fontSize: 19),
                          ),
                          Text(
                            '$unreadCount unread notifications',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: DairyTypography.body(
                              color: DairyColors.textMuted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (unreadCount > 0)
                      TextButton(
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _items = _items
                                .map((e) => e.copyWith(isRead: true))
                                .toList();
                          });
                        },
                        child: Text(
                          'Mark all read',
                          maxLines: 1,
                          softWrap: false,
                          style: DairyTypography.body(
                            color: DairyColors.primaryMedium,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Category Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: DairySpacing.screenMargin,
                  vertical: 8,
                ),
                child: Row(
                  children: List.generate(_categories.length, (i) {
                    final cat = _categories[i];
                    final selected = cat == _selectedCategory;
                    return Padding(
                      padding: EdgeInsets.only(
                        right: i < _categories.length - 1 ? 8 : 0,
                      ),
                      child: ChoiceChip(
                        label: Text(cat),
                        selected: selected,
                        onSelected: (_) =>
                            setState(() => _selectedCategory = cat),
                        selectedColor: DairyColors.primaryMedium,
                        backgroundColor: DairyColors.surfaceSolid,
                        side: BorderSide(
                          color: selected
                              ? DairyColors.primaryMedium
                              : DairyColors.border,
                        ),
                        labelStyle: DairyTypography.body(
                          color: selected
                              ? Colors.white
                              : DairyColors.primaryMedium,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    );
                  }),
                ),
              ),

              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          'No alerts in this category',
                          style: DairyTypography.body(
                            color: DairyColors.textMuted,
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          DairySpacing.screenMargin,
                          4,
                          DairySpacing.screenMargin,
                          DairySpacing.lg,
                        ),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: DairySpacing.cardGap),
                        itemBuilder: (context, i) {
                          final item = filtered[i];
                          final (icon, bg, fg) = switch (item.category) {
                            'Extra Milk' => (
                                Icons.bolt_rounded,
                                DairyColors.partialBg,
                                DairyColors.partialFg,
                              ),
                            'Pause' => (
                                Icons.beach_access_rounded,
                                DairyColors.pendingBg,
                                DairyColors.pendingFg,
                              ),
                            'Sync' => (
                                Icons.cloud_done_outlined,
                                DairyColors.paidBg,
                                DairyColors.paidFg,
                              ),
                            _ => (
                                Icons.alt_route_rounded,
                                DairyColors.surfaceMuted,
                                DairyColors.primary,
                              ),
                          };

                          return InkWell(
                            onTap: () {
                              setState(() {
                                _items = _items
                                    .map((e) => e.id == item.id
                                        ? e.copyWith(isRead: true)
                                        : e)
                                    .toList();
                              });
                            },
                            borderRadius: BorderRadius.circular(
                              DairySpacing.cardRadius,
                            ),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: DairyColors.surface,
                                borderRadius: BorderRadius.circular(
                                  DairySpacing.cardRadius,
                                ),
                                border: Border.all(
                                  color: item.isRead
                                      ? DairyColors.border
                                      : DairyColors.primaryMedium,
                                  width: item.isRead ? 1 : 1.3,
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: bg,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(icon, color: fg, size: 20),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                item.title,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: DairyTypography.body(
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              item.timeAgo,
                                              style: DairyTypography.body(
                                                color: DairyColors.textMuted,
                                                fontSize: 11,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          item.body,
                                          style: DairyTypography.body(
                                            color: DairyColors.textMuted,
                                            fontSize: 12.5,
                                          ),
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
        ),
      ),
    );
  }
}
