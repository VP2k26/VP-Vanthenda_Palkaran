import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../../core/routing/app_routes.dart';
import '../../../../../core/widgets/gradient_background.dart';
import '../../providers/customer_profile_provider.dart';
import '../../providers/customer_vendor_provider.dart';

class CustomerHomeScreen extends ConsumerStatefulWidget {
  const CustomerHomeScreen({super.key});

  @override
  ConsumerState<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends ConsumerState<CustomerHomeScreen> {
  static const Color _bg = Color(0xFFF7F2E7);
  static const Color _surface = Color(0xEAFFFBEA);
  static const Color _darkBrown = Color(0xFF3D2314);
  static const Color _mediumBrown = Color(0xFF5A3E2B);
  static const Color _subText = Color(0xFF6E5647);
  static const Color _border = Color(0xFFE8DFC8);
  static const Color _goldAccent = Color(0xFFFFF3AB);
  static const Color _quickBtnBg = Color(0xFFFFF2A8);
  static const Color _quickBtnBorder = Color(0xFFE8D38A);
  static const Color _greenBadgeBg = Color(0xFFE8F5E9);
  static const Color _greenBadgeText = Color(0xFF2E7D32);
  static const Color _amberBadgeBg = Color(0xFFFFF8E1);
  static const Color _amberBadgeText = Color(0xFFB45309);

  final bool _isDeliveredToday = true;
  final String _deliveryTime = '06:15 AM';

  double get _todayQty =>
      ref.read(customerSubscriptionProvider).totalDailyQty > 0
      ? ref.read(customerSubscriptionProvider).totalDailyQty
      : 1.5;
  String get _assignedPaalkaran =>
      ref.read(customerSubscriptionProvider).vendor.assignedPaalkaran;
  String get _paalkaranPhone =>
      ref.read(customerSubscriptionProvider).vendor.paalkaranPhone;
  String get _paalkaranRoute =>
      ref.read(customerSubscriptionProvider).vendor.area;

  bool _isQuickActionsExpanded = false;
  final ScrollController _scrollController = ScrollController();

  // â”€â”€ Top Floating Notification Pill State â”€â”€
  bool _showTopNotice = false;
  String _topNoticeTitle = '';
  String _topNoticeSubtitle = '';
  String? _topNoticeRoute;
  Timer? _topNoticeTimer;

  void _triggerTopNotice({
    required String title,
    required String subtitle,
    String? route,
  }) {
    _topNoticeTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _topNoticeTitle = title;
      _topNoticeSubtitle = subtitle;
      _topNoticeRoute = route;
      _showTopNotice = true;
    });
    _topNoticeTimer = Timer(const Duration(milliseconds: 4500), () {
      _dismissTopNotice();
    });
  }

  void _dismissTopNotice() {
    _topNoticeTimer?.cancel();
    if (!mounted) return;
    if (_showTopNotice) {
      setState(() => _showTopNotice = false);
    }
  }

  /// Shows a smooth milk-themed loading -> animated tick success popup,
  /// then slides down the sleek top notification pill.
  Future<void> _runMilkActionFlow({
    required IconData loadingIcon,
    required String loadingMessage,
    required String successTitle,
    required String successDetail,
    required String noticeTitle,
    required String noticeSubtitle,
    String? noticeRoute,
  }) async {
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: _darkBrown.withValues(alpha: 0.35),
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (ctx, anim1, anim2) => _MilkSuccessFlowDialog(
        loadingIcon: loadingIcon,
        loadingMessage: loadingMessage,
        successTitle: successTitle,
        successDetail: successDetail,
      ),
      transitionBuilder: (ctx, anim, secAnim, child) => FadeTransition(
        opacity: anim,
        child: ScaleTransition(
          scale: Tween<double>(
            begin: 0.9,
            end: 1.0,
          ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutBack)),
          child: child,
        ),
      ),
    );
    if (!mounted) return;
    _triggerTopNotice(
      title: noticeTitle,
      subtitle: noticeSubtitle,
      route: noticeRoute,
    );
  }

  Widget _buildTopNotificationPill() {
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: _darkBrown, width: 1.15),
          boxShadow: [
            BoxShadow(
              color: _darkBrown.withValues(alpha: 0.16),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: _border, width: 1.2),
              ),
              child: const Center(
                child: Icon(
                  Icons.notifications_active_rounded,
                  color: _darkBrown,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _topNoticeTitle,
                    style: GoogleFonts.outfit(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _darkBrown,
                      height: 1.25,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _topNoticeSubtitle,
                          style: GoogleFonts.outfit(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: _darkBrown,
                            height: 1.25,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          final route = _topNoticeRoute;
                          _dismissTopNotice();
                          if (route != null) {
                            context.push(route);
                          }
                        },
                        child: Text(
                          'View Details',
                          style: GoogleFonts.outfit(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: _darkBrown,
                            decoration: TextDecoration.underline,
                            decorationColor: _darkBrown,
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
  }

  void _toggleQuickActions() {
    HapticFeedback.selectionClick();
    setState(() {
      _isQuickActionsExpanded = !_isQuickActionsExpanded;
    });
  }

  void _scrollToLiveRoute() {
    HapticFeedback.lightImpact();
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _showAppBottomSheet({
    required Widget Function(BuildContext ctx) builder,
  }) {
    HapticFeedback.mediumImpact();
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            left: 20,
            right: 20,
            top: 12,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: _darkBrown.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                builder(ctx),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSheetHeader(
    BuildContext ctx, {
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.fraunces(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: _darkBrown,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      subtitle,
                      style: GoogleFonts.outfit(
                        fontSize: 11.5,
                        color: _subText,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 4),
        IconButton(
          onPressed: () => Navigator.pop(ctx),
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          padding: EdgeInsets.zero,
          icon: const Icon(Icons.close_rounded, color: _darkBrown, size: 20),
        ),
      ],
    );
  }

  // â”€â”€ 1. Extra Milk Bottom-to-Top Sheet â”€â”€
  void _showExtraMilkSheet() {
    DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
    String selectedSession = 'Morning (05:30 AM)';
    String selectedVariety = 'Cow Milk (â‚¹54/L)';
    double selectedQty = 1.0;

    _showAppBottomSheet(
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final pricePerLiter = selectedVariety.contains('Buffalo')
              ? 68.0
              : 54.0;
          final totalPrice = (selectedQty * pricePerLiter).toStringAsFixed(0);

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSheetHeader(
                ctx,
                icon: Icons.water_drop_rounded,
                iconBg: _goldAccent,
                iconColor: _darkBrown,
                title: 'Order Extra Milk',
                subtitle: 'Doorstep drop for tomorrow or selected date',
              ),
              const SizedBox(height: 16),

              // Delivery Date Picker
              Text(
                'DELIVERY DATE',
                style: GoogleFonts.outfit(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                  color: _subText,
                ),
              ),
              const SizedBox(height: 6),
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: selectedDate,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 30)),
                    builder: (context, child) => Theme(
                      data: Theme.of(context).copyWith(
                        colorScheme: const ColorScheme.light(
                          primary: _darkBrown,
                          onPrimary: Color(0xFFFFFDF5),
                          surface: Color(0xFFFAF6EE),
                          onSurface: _darkBrown,
                        ),
                      ),
                      child: child!,
                    ),
                  );
                  if (picked != null) {
                    setSheetState(() => selectedDate = picked);
                  }
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: _bg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _border),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_rounded,
                        size: 16,
                        color: _darkBrown,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          DateFormat('EEE, d MMM yyyy').format(selectedDate),
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: _darkBrown,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Change',
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFFB45309),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Session (Morning vs Evening)
              Text(
                'DELIVERY SESSION',
                style: GoogleFonts.outfit(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                  color: _subText,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: _buildSheetSelectOption(
                      label: 'Morning (05:30 AM)',
                      isSelected: selectedSession.startsWith('Morning'),
                      onTap: () => setSheetState(
                        () => selectedSession = 'Morning (05:30 AM)',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildSheetSelectOption(
                      label: 'Evening (05:00 PM)',
                      isSelected: selectedSession.startsWith('Evening'),
                      onTap: () => setSheetState(
                        () => selectedSession = 'Evening (05:00 PM)',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Variety
              Text(
                'MILK VARIETY',
                style: GoogleFonts.outfit(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                  color: _subText,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: _buildSheetSelectOption(
                      label: 'Cow Milk (â‚¹54/L)',
                      isSelected: selectedVariety.startsWith('Cow'),
                      onTap: () => setSheetState(
                        () => selectedVariety = 'Cow Milk (â‚¹54/L)',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildSheetSelectOption(
                      label: 'Buffalo Milk (â‚¹68/L)',
                      isSelected: selectedVariety.startsWith('Buffalo'),
                      onTap: () => setSheetState(
                        () => selectedVariety = 'Buffalo Milk (â‚¹68/L)',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Quantity Stepper
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: _bg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'EXTRA QUANTITY',
                            style: GoogleFonts.outfit(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: _subText,
                            ),
                          ),
                          Text(
                            'â‚¹$totalPrice estimated',
                            style: GoogleFonts.outfit(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: _darkBrown,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          constraints: const BoxConstraints(
                            minWidth: 34,
                            minHeight: 34,
                          ),
                          padding: EdgeInsets.zero,
                          onPressed: selectedQty > 0.5
                              ? () => setSheetState(() => selectedQty -= 0.5)
                              : null,
                          icon: const Icon(
                            Icons.remove_circle_outline_rounded,
                            color: _darkBrown,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: _surface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: _border),
                          ),
                          child: Text(
                            '${selectedQty.toStringAsFixed(1)} L',
                            style: GoogleFonts.fraunces(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _darkBrown,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          constraints: const BoxConstraints(
                            minWidth: 34,
                            minHeight: 34,
                          ),
                          padding: EdgeInsets.zero,
                          onPressed: selectedQty < 5.0
                              ? () => setSheetState(() => selectedQty += 0.5)
                              : null,
                          icon: const Icon(
                            Icons.add_circle_outline_rounded,
                            color: _darkBrown,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Submit button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _darkBrown,
                    foregroundColor: const Color(0xFFFFFDF5),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    Navigator.pop(ctx);
                    final nowDate = DateUtils.dateOnly(DateTime.now());
                    final targetDate = DateUtils.dateOnly(selectedDate);
                    final isTomorrow =
                        targetDate.difference(nowDate).inDays == 1;
                    final sessionWord = selectedSession.startsWith('Morning')
                        ? 'morning'
                        : 'evening';
                    final whenLabel = isTomorrow
                        ? 'tomorrow $sessionWord'
                        : '${DateFormat('EEE, d MMM').format(selectedDate)} $sessionWord';
                    final newTotal = (_todayQty + selectedQty).toStringAsFixed(
                      1,
                    );
                    final extraStr = selectedQty.toStringAsFixed(1);

                    _runMilkActionFlow(
                      loadingIcon: Icons.water_drop_rounded,
                      loadingMessage: 'Updating your milk drop...',
                      successTitle: 'Milk Drop Updated!',
                      successDetail:
                          '${newTotal}L (+${extraStr}L Extra) â€¢ $whenLabel',
                      noticeTitle:
                          'Milk drop updated: ${newTotal}L (+${extraStr}L Extra)',
                      noticeSubtitle: 'for $whenLabel',
                      noticeRoute: AppRoutes.customerRequests,
                    );
                  },
                  child: Text(
                    'Confirm Extra ${selectedQty.toStringAsFixed(1)}L (â‚¹$totalPrice)',
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
            ],
          );
        },
      ),
    );
  }

  // â”€â”€ 2. Vacation Pause Bottom-to-Top Sheet â”€â”€
  void _showVacationPauseSheet() {
    DateTime vacationStart = DateTime.now().add(const Duration(days: 1));
    DateTime vacationEnd = DateTime.now().add(const Duration(days: 4));
    bool pauseMorning = true;
    bool pauseEvening = true;

    _showAppBottomSheet(
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final days = vacationEnd.difference(vacationStart).inDays + 1;
          final savedLiters = (days * _todayQty).toStringAsFixed(1);

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSheetHeader(
                ctx,
                icon: Icons.beach_access_rounded,
                iconBg: _amberBadgeBg,
                iconColor: const Color(0xFFB45309),
                title: 'Pause for Vacation',
                subtitle: 'Stop drops & pause billing while traveling',
              ),
              const SizedBox(height: 16),

              // Dates Picker Container
              InkWell(
                onTap: () async {
                  final picked = await showDateRangePicker(
                    context: ctx,
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 90)),
                    initialDateRange: DateTimeRange(
                      start: vacationStart,
                      end: vacationEnd,
                    ),
                    builder: (context, child) => Theme(
                      data: Theme.of(context).copyWith(
                        colorScheme: const ColorScheme.light(
                          primary: _darkBrown,
                          onPrimary: Color(0xFFFFFDF5),
                          surface: Color(0xFFFAF6EE),
                          onSurface: _darkBrown,
                        ),
                      ),
                      child: child!,
                    ),
                  );
                  if (picked != null) {
                    setSheetState(() {
                      vacationStart = picked.start;
                      vacationEnd = picked.end;
                    });
                  }
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _bg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'PAUSE PERIOD ($days DAYS)',
                              style: GoogleFonts.outfit(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: _subText,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${DateFormat('d MMM').format(vacationStart)} âž” ${DateFormat('d MMM yyyy').format(vacationEnd)}',
                              style: GoogleFonts.fraunces(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: _darkBrown,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: _surface,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: _border),
                        ),
                        child: Text(
                          'Select Dates',
                          style: GoogleFonts.outfit(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFFB45309),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Session Toggles
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _border),
                ),
                child: Column(
                  children: [
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      activeColor: _darkBrown,
                      title: Text(
                        'Pause Morning Deliveries (05:30 AM)',
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _darkBrown,
                        ),
                      ),
                      value: pauseMorning,
                      onChanged: (val) =>
                          setSheetState(() => pauseMorning = val ?? true),
                    ),
                    const Divider(height: 8),
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      activeColor: _darkBrown,
                      title: Text(
                        'Pause Evening Deliveries (05:00 PM)',
                        style: GoogleFonts.outfit(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _darkBrown,
                        ),
                      ),
                      value: pauseEvening,
                      onChanged: (val) =>
                          setSheetState(() => pauseEvening = val ?? true),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Savings banner
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _border),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.savings_outlined,
                      color: _darkBrown,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Estimated: $savedLiters Liters saved while away!',
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _darkBrown,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _darkBrown,
                    foregroundColor: const Color(0xFFFFFDF5),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    Navigator.pop(ctx);
                    final sStr = DateFormat('d MMM').format(vacationStart);
                    final eStr = DateFormat('d MMM').format(vacationEnd);
                    _runMilkActionFlow(
                      loadingIcon: Icons.beach_access_rounded,
                      loadingMessage: 'Scheduling vacation pause...',
                      successTitle: 'Deliveries Paused!',
                      successDetail:
                          '$days Days ($sStr â€“ $eStr) â€¢ $savedLiters L Saved',
                      noticeTitle: 'Milk drops paused: $sStr â€“ $eStr',
                      noticeSubtitle: '$days days ($savedLiters L saved)',
                      noticeRoute: AppRoutes.customerRequests,
                    );
                  },
                  child: Text(
                    'Confirm Vacation Pause ($days Days)',
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
            ],
          );
        },
      ),
    );
  }

  // â”€â”€ 3. Pay Bill Bottom-to-Top Sheet â”€â”€
  void _showPayBillSheet() {
    _showAppBottomSheet(
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSheetHeader(
            ctx,
            icon: Icons.qr_code_2_rounded,
            iconBg: _goldAccent,
            iconColor: _darkBrown,
            title: 'Instant Bill Payment',
            subtitle: 'Pay milk dues with zero fee UPI',
          ),
          const SizedBox(height: 16),

          // Amount Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _bg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _border),
            ),
            child: Column(
              children: [
                Text(
                  'TOTAL OUTSTANDING DUE',
                  style: GoogleFonts.outfit(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: _subText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'â‚¹1,240',
                  style: GoogleFonts.fraunces(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: _darkBrown,
                  ),
                ),
                Text(
                  'For 23 Liters â€¢ November 2026',
                  style: GoogleFonts.outfit(fontSize: 12, color: _mediumBrown),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Pay via UPI Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _darkBrown,
                foregroundColor: const Color(0xFFFFFDF5),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              icon: const Icon(Icons.flash_on_rounded, size: 18),
              label: Text(
                'Pay â‚¹1,240 via UPI (GPay / PhonePe)',
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: () {
                HapticFeedback.lightImpact();
                Navigator.pop(ctx);
                _runMilkActionFlow(
                  loadingIcon: Icons.qr_code_2_rounded,
                  loadingMessage: 'Processing UPI payment...',
                  successTitle: 'Milk Bill Paid!',
                  successDetail: 'â‚¹1,240 Paid via UPI â€¢ November 2026',
                  noticeTitle: 'Bill payment confirmed: â‚¹1,240 paid',
                  noticeSubtitle: 'for November 2026 milk drops',
                  noticeRoute: AppRoutes.customerBills,
                );
              },
            ),
          ),
          const SizedBox(height: 10),

          Center(
            child: TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                context.push(AppRoutes.customerBills);
              },
              child: Text(
                'View Full Bill Statement & Breakdown â†’',
                style: GoogleFonts.outfit(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFFB45309),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // â”€â”€ 4. Milk Card Bottom-to-Top Sheet â”€â”€
  void _showMilkCardSheet() {
    _showAppBottomSheet(
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSheetHeader(
            ctx,
            icon: Icons.calendar_month_rounded,
            iconBg: _goldAccent,
            iconColor: _darkBrown,
            title: '30-Day Milk Card',
            subtitle: 'Monthly doorstep delivery ledger',
          ),
          const SizedBox(height: 14),

          // Summary Stats Strip
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _bg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _border),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'TOTAL LITERS',
                        style: GoogleFonts.outfit(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: _subText,
                        ),
                      ),
                      Text(
                        '28.5 L',
                        style: GoogleFonts.fraunces(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: _darkBrown,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _border),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'DAYS DELIVERED',
                        style: GoogleFonts.outfit(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: _subText,
                        ),
                      ),
                      Text(
                        '26 / 30 Days',
                        style: GoogleFonts.fraunces(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: _darkBrown,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // View Full Matrix Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _darkBrown,
                foregroundColor: const Color(0xFFFFFDF5),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              icon: const Icon(Icons.table_chart_rounded, size: 18),
              label: Text(
                'Open 30-Day Calendar Matrix â†’',
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: () {
                HapticFeedback.lightImpact();
                Navigator.pop(ctx);
                context.push(AppRoutes.customerMilkCard);
              },
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  // â”€â”€ 5. Past Bills Bottom-to-Top Sheet â”€â”€
  void _showPastBillsSheet() {
    _showAppBottomSheet(
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSheetHeader(
            ctx,
            icon: Icons.receipt_long_rounded,
            iconBg: _goldAccent,
            iconColor: _darkBrown,
            title: 'Past Bills & Receipts',
            subtitle: 'Monthly invoices and payment history',
          ),
          const SizedBox(height: 14),

          // Past bills list
          _buildSheetBillRow('October 2026', '31.0L', 'â‚¹1,674', true),
          _buildSheetBillRow('September 2026', '30.0L', 'â‚¹1,620', true),
          _buildSheetBillRow('August 2026', '31.0L', 'â‚¹1,674', true),
          const SizedBox(height: 14),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: _darkBrown,
                side: const BorderSide(color: _border),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                HapticFeedback.lightImpact();
                Navigator.pop(ctx);
                context.push(AppRoutes.customerBills);
              },
              child: Text(
                'View All Past Billing Statements â†’',
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildSheetBillRow(
    String month,
    String liters,
    String amount,
    bool isPaid,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  month,
                  style: GoogleFonts.fraunces(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _darkBrown,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '$liters delivered',
                  style: GoogleFonts.outfit(fontSize: 11, color: _subText),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                amount,
                style: GoogleFonts.outfit(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: _darkBrown,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: _border),
                ),
                child: Text(
                  'PAID',
                  style: GoogleFonts.outfit(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: _darkBrown,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // â”€â”€ 6. Delivery Alerts Bottom-to-Top Sheet â”€â”€
  void _showDeliveryAlertsSheet() {
    _showAppBottomSheet(
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSheetHeader(
            ctx,
            icon: Icons.notifications_active_rounded,
            iconBg: _goldAccent,
            iconColor: _darkBrown,
            title: 'Doorstep Delivery Alerts',
            subtitle: 'Live alerts & paalkaran doorstep status',
          ),
          const SizedBox(height: 14),

          // Alert Items
          _buildSheetAlertCard(
            icon: Icons.check_circle_rounded,
            iconColor: _darkBrown,
            title: 'Morning Milk Dropped at Gate',
            time: 'Today, 06:15 AM',
            body:
                '1.5 Liters Cow Milk was placed in your wire doorstep basket by Murugan.',
          ),
          _buildSheetAlertCard(
            icon: Icons.thumb_up_alt_rounded,
            iconColor: const Color(0xFFB45309),
            title: 'Extra Milk Request Approved',
            time: 'Yesterday, 08:30 PM',
            body:
                'Your extra 1.0L request for today was approved by the dairy depot.',
          ),
          const SizedBox(height: 14),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: _darkBrown,
                side: const BorderSide(color: _border),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                HapticFeedback.lightImpact();
                Navigator.pop(ctx);
                context.push(AppRoutes.customerNotifications);
              },
              child: Text(
                'Open All Notifications & Alerts â†’',
                style: GoogleFonts.outfit(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildSheetAlertCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String time,
    required String body,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: GoogleFonts.fraunces(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: _darkBrown,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      time,
                      style: GoogleFonts.outfit(fontSize: 10, color: _subText),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: GoogleFonts.outfit(fontSize: 11.5, color: _subText),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSheetSelectOption({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      splashColor: _darkBrown.withValues(alpha: 0.08),
      highlightColor: _darkBrown.withValues(alpha: 0.05),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: isSelected ? _darkBrown : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? _darkBrown : _border,
            width: isSelected ? 1.4 : 1,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: GoogleFonts.outfit(
              fontSize: 11.5,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? Colors.white : _mediumBrown,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _topNoticeTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _callPaalkaran() async {
    HapticFeedback.lightImpact();
    final clean = _paalkaranPhone.replaceAll(RegExp(r'\D'), '');
    final uri = Uri(scheme: 'tel', path: clean);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(customerSubscriptionProvider);
    final customerProfile = ref.watch(customerProfileProvider);
    final now = DateTime.now();
    final dateStr = DateFormat('EEEE, d MMM').format(now);
    final monthStr = DateFormat('MMMM yyyy').format(now);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GradientBackground(
        child: Stack(
          children: [
            SafeArea(
              top: false,
              child: Column(
                children: [
                  // â”€â”€ 1. Top Header Bar (Matching Layout) â”€â”€
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.only(
                      top: MediaQuery.of(context).padding.top + 8,
                      bottom: 14,
                      left: 18,
                      right: 18,
                    ),
                    decoration: BoxDecoration(
                      color: _goldAccent.withValues(alpha: 0.55),
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(24),
                      ),
                      border: Border(
                        bottom: BorderSide(
                          color: _border.withValues(alpha: 0.7),
                          width: 1,
                        ),
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0A000000),
                          blurRadius: 10,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Profile Icon (Left)
                        InkWell(
                          onTap: () {
                            HapticFeedback.lightImpact();
                            context.push(AppRoutes.customerProfileUser);
                          },
                          borderRadius: BorderRadius.circular(22),
                          splashColor: _darkBrown.withValues(alpha: 0.08),
                          highlightColor: _darkBrown.withValues(alpha: 0.05),
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: _goldAccent,
                              shape: BoxShape.circle,
                              border: Border.all(color: _darkBrown, width: 1.5),
                            ),
                            child: ClipOval(
                              child: SvgPicture.asset(
                                customerProfile.profileSvgAsset,
                                fit: BoxFit.cover,
                                colorFilter: const ColorFilter.mode(
                                  _darkBrown,
                                  BlendMode.srcIn,
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(width: 12),

                        // Greeting: Left-aligned next to Profile Icon
                        Expanded(
                          child: Text(
                            'Hi, ${customerProfile.firstName}',
                            style: GoogleFonts.fraunces(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: _darkBrown,
                              letterSpacing: -0.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),

                        // Notification Bell (Right)
                        Stack(
                          children: [
                            IconButton(
                              icon: const Icon(
                                Icons.notifications_rounded,
                                color: _darkBrown,
                                size: 25,
                              ),
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shape: const CircleBorder(),
                              ),
                              onPressed: () {
                                HapticFeedback.lightImpact();
                                context.push(AppRoutes.customerNotifications);
                              },
                            ),
                            Positioned(
                              top: 9,
                              right: 9,
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFD32F2F),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // â”€â”€ Main Scrollable Body â”€â”€
                  Expanded(
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // â”€â”€ 2. Hero Card: Today's Doorstep Delivery â”€â”€
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: _surface,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(color: _border, width: 1.2),
                              boxShadow: [
                                BoxShadow(
                                  color: _darkBrown.withValues(alpha: 0.04),
                                  blurRadius: 14,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Date & Delivery Status Badge
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        dateStr,
                                        style: GoogleFonts.outfit(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: _subText,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _isDeliveredToday
                                            ? _greenBadgeBg
                                            : _amberBadgeBg,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            _isDeliveredToday
                                                ? Icons.check_circle_rounded
                                                : Icons.access_time_rounded,
                                            size: 14,
                                            color: _isDeliveredToday
                                                ? _greenBadgeText
                                                : _amberBadgeText,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            _isDeliveredToday
                                                ? 'Dropped at $_deliveryTime'
                                                : 'Expected by 06:30 AM',
                                            style: GoogleFonts.outfit(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: _isDeliveredToday
                                                  ? _greenBadgeText
                                                  : _amberBadgeText,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),

                                // Milk Qty & Details
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Container(
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        color: _goldAccent,
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: const Icon(
                                        Icons.water_drop_rounded,
                                        color: _darkBrown,
                                        size: 26,
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Text(
                                                '${_todayQty.toStringAsFixed(1)} Liters',
                                                style: GoogleFonts.fraunces(
                                                  fontSize: 22,
                                                  fontWeight: FontWeight.w700,
                                                  color: _darkBrown,
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 2,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: const Color(
                                                    0x1A3D2314,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: Text(
                                                  'Morning Drop',
                                                  style: GoogleFonts.outfit(
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.w600,
                                                    color: _darkBrown,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'Fresh Farm Cow Milk â€¢ Pure & Unadulterated',
                                            style: GoogleFonts.outfit(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w500,
                                              color: _mediumBrown,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),

                                // Paalkaran / Delivery Partner Chip
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 9,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF7F2E7),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: _border),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Row(
                                          children: [
                                            const Icon(
                                              Icons.delivery_dining_rounded,
                                              size: 18,
                                              color: _darkBrown,
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Text(
                                                    'Delivered by $_assignedPaalkaran',
                                                    style: GoogleFonts.outfit(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: _darkBrown,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                  Text(
                                                    _paalkaranRoute,
                                                    style: GoogleFonts.outfit(
                                                      fontSize: 11,
                                                      color: _subText,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      InkWell(
                                        onTap: _callPaalkaran,
                                        borderRadius: BorderRadius.circular(10),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: _darkBrown,
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.call,
                                                color: Color(0xFFFFFDF5),
                                                size: 13,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                'Call',
                                                style: GoogleFonts.outfit(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: const Color(
                                                    0xFFFFFDF5,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),

                          // â”€â”€ 3. Quick Actions Section (GPay-Style Expandable Layout) â”€â”€
                          GestureDetector(
                            onVerticalDragEnd: (details) {
                              if (details.primaryVelocity != null) {
                                if (details.primaryVelocity! > 180 &&
                                    !_isQuickActionsExpanded) {
                                  _toggleQuickActions();
                                } else if (details.primaryVelocity! < -180 &&
                                    _isQuickActionsExpanded) {
                                  _toggleQuickActions();
                                }
                              }
                            },
                            child: AnimatedSize(
                              duration: const Duration(milliseconds: 320),
                              curve: Curves.easeInOutCubic,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Quick actions',
                                        style: GoogleFonts.fraunces(
                                          fontSize: 16.5,
                                          fontWeight: FontWeight.w700,
                                          color: _darkBrown,
                                        ),
                                      ),
                                      InkWell(
                                        onTap: _toggleQuickActions,
                                        borderRadius: BorderRadius.circular(16),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 11,
                                            vertical: 5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFFFF0D4),
                                            borderRadius: BorderRadius.circular(
                                              16,
                                            ),
                                            border: Border.all(
                                              color: const Color(0xFFECD89D),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                _isQuickActionsExpanded
                                                    ? Icons
                                                          .keyboard_arrow_up_rounded
                                                    : Icons
                                                          .keyboard_arrow_down_rounded,
                                                size: 16,
                                                color: const Color(0xFFB45309),
                                              ),
                                              const SizedBox(width: 3),
                                              Text(
                                                _isQuickActionsExpanded
                                                    ? 'See Less'
                                                    : 'See More',
                                                style: GoogleFonts.outfit(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: const Color(
                                                    0xFFB45309,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 15),

                                  if (!_isQuickActionsExpanded) ...[
                                    // Collapsed: 4 Squircle Action Buttons in 1 Row
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: _buildQuickActionButton(
                                            icon: Icons.water_drop_rounded,
                                            label: 'Extra\nMilk',
                                            onTap: _showExtraMilkSheet,
                                          ),
                                        ),
                                        Expanded(
                                          child: _buildQuickActionButton(
                                            icon: Icons.beach_access_rounded,
                                            label: 'Vacation\nPause',
                                            onTap: _showVacationPauseSheet,
                                          ),
                                        ),
                                        Expanded(
                                          child: _buildQuickActionButton(
                                            icon: Icons.qr_code_2_rounded,
                                            label: 'Pay\nBill',
                                            onTap: _showPayBillSheet,
                                          ),
                                        ),
                                        Expanded(
                                          child: _buildQuickActionButton(
                                            icon: Icons.phone_in_talk_rounded,
                                            label: 'Call\nPaalkaran',
                                            onTap: _callPaalkaran,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ] else ...[
                                    // Expanded: 4-Column Squircle Grid (2 Rows of 4) Sliding Down
                                    GridView.count(
                                      shrinkWrap: true,
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      crossAxisCount: 4,
                                      crossAxisSpacing: 8,
                                      mainAxisSpacing: 14,
                                      childAspectRatio: 0.62,
                                      children: [
                                        // â”€â”€ Row 1 (4 items) â”€â”€
                                        _buildQuickActionButton(
                                          icon: Icons.water_drop_rounded,
                                          label: 'Extra\nMilk',
                                          onTap: _showExtraMilkSheet,
                                        ),
                                        _buildQuickActionButton(
                                          icon: Icons.beach_access_rounded,
                                          label: 'Vacation\nPause',
                                          onTap: _showVacationPauseSheet,
                                        ),
                                        _buildQuickActionButton(
                                          icon: Icons.qr_code_2_rounded,
                                          label: 'Pay\nBill',
                                          onTap: _showPayBillSheet,
                                        ),
                                        _buildQuickActionButton(
                                          icon: Icons.phone_in_talk_rounded,
                                          label: 'Call\nPaalkaran',
                                          onTap: _callPaalkaran,
                                        ),

                                        // â”€â”€ Row 2 (4 items) â”€â”€
                                        _buildQuickActionButton(
                                          icon: Icons.calendar_month_rounded,
                                          label: 'Milk\nCard',
                                          onTap: _showMilkCardSheet,
                                        ),
                                        _buildQuickActionButton(
                                          icon: Icons.receipt_long_rounded,
                                          label: 'Past\nBills',
                                          onTap: _showPastBillsSheet,
                                        ),
                                        _buildQuickActionButton(
                                          icon: Icons
                                              .notifications_active_rounded,
                                          label: 'Delivery\nAlerts',
                                          onTap: _showDeliveryAlertsSheet,
                                        ),
                                        _buildQuickActionButton(
                                          icon: Icons.route_rounded,
                                          label: 'Live\nRoute',
                                          onTap: _scrollToLiveRoute,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),

                                    // Collapse Drag Handle Bar at Bottom
                                    Center(
                                      child: InkWell(
                                        onTap: _toggleQuickActions,
                                        borderRadius: BorderRadius.circular(16),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 6,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                width: 32,
                                                height: 3.5,
                                                decoration: BoxDecoration(
                                                  color: _darkBrown.withValues(
                                                    alpha: 0.25,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(2),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                'See less',
                                                style: GoogleFonts.outfit(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: const Color(
                                                    0xFFB45309,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 2),
                                              const Icon(
                                                Icons.keyboard_arrow_up_rounded,
                                                size: 16,
                                                color: Color(0xFFB45309),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),

                          // â”€â”€ 4. Calender Section (Matching Layout) â”€â”€
                          Text(
                            'Calender',
                            style: GoogleFonts.fraunces(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                              color: _darkBrown,
                            ),
                          ),
                          const SizedBox(height: 12),

                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: _surface,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(color: _border),
                              boxShadow: [
                                BoxShadow(
                                  color: _darkBrown.withValues(alpha: 0.03),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.calendar_month_rounded,
                                            size: 18,
                                            color: _darkBrown,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              '$monthStr Consumption',
                                              style: GoogleFonts.fraunces(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                                color: _darkBrown,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFFEBEE),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        'â‚¹1,240 Due',
                                        style: GoogleFonts.outfit(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: const Color(0xFFC62828),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),

                                // Mini Weekday Delivery Matrix Row
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    _buildMiniDayPill('Mon', '1.0L', true),
                                    _buildMiniDayPill('Tue', '1.0L', true),
                                    _buildMiniDayPill('Wed', '1.5L', true),
                                    _buildMiniDayPill('Thu', '1.0L', true),
                                    _buildMiniDayPill('Fri', '1.0L', true),
                                    _buildMiniDayPill('Sat', '1.0L', true),
                                    _buildMiniDayPill('Sun', 'Paused', false),
                                  ],
                                ),
                                const SizedBox(height: 14),

                                // Action buttons: Pay via UPI & Open Full Calendar
                                Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: _darkBrown,
                                          foregroundColor: const Color(
                                            0xFFFFFDF5,
                                          ),
                                          elevation: 0,
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 11,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                        ),
                                        icon: const Icon(
                                          Icons.qr_code_2_rounded,
                                          size: 16,
                                        ),
                                        label: Text(
                                          'Pay via UPI',
                                          style: GoogleFonts.outfit(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        onPressed: () {
                                          HapticFeedback.lightImpact();
                                          context.push(AppRoutes.customerBills);
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: OutlinedButton(
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: _darkBrown,
                                          side: const BorderSide(
                                            color: _border,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 11,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                        ),
                                        child: Text(
                                          'Full Calendar â†’',
                                          style: GoogleFonts.outfit(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        onPressed: () {
                                          HapticFeedback.lightImpact();
                                          context.push(
                                            AppRoutes.customerMilkCard,
                                          );
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 22),

                          // â”€â”€ 5. Vendor Live Route Section (Matching Layout) â”€â”€
                          Text(
                            'vendor live route',
                            style: GoogleFonts.fraunces(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                              color: _darkBrown,
                            ),
                          ),
                          const SizedBox(height: 12),

                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: _surface,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(color: _border),
                              boxShadow: [
                                BoxShadow(
                                  color: _darkBrown.withValues(alpha: 0.03),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Paalkaran Header Info Row
                                Row(
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: _goldAccent,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Icon(
                                        Icons.moped_rounded,
                                        color: _darkBrown,
                                        size: 24,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '$_assignedPaalkaran on Route 1',
                                            style: GoogleFonts.fraunces(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: _darkBrown,
                                            ),
                                          ),
                                          Text(
                                            'West Car St â†’ North Car St',
                                            style: GoogleFonts.outfit(
                                              fontSize: 11.5,
                                              color: _subText,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _greenBadgeBg,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 6,
                                            height: 6,
                                            decoration: const BoxDecoration(
                                              color: Color(0xFF2E7D32),
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            'Live',
                                            style: GoogleFonts.outfit(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                              color: _greenBadgeText,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),

                                // ETA & House Proximity Banner
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFF9E6),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(0xFFF3E2B0),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.access_time_filled_rounded,
                                        size: 18,
                                        color: Color(0xFFB45309),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: RichText(
                                          text: TextSpan(
                                            style: GoogleFonts.outfit(
                                              fontSize: 12,
                                              color: _darkBrown,
                                            ),
                                            children: const [
                                              TextSpan(
                                                text: 'Doorstep Drop ETA: ',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              TextSpan(
                                                text:
                                                    '~15 mins (Est. 06:30 AM)',
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '3 houses away',
                                        style: GoogleFonts.outfit(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                          color: const Color(0xFFB45309),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),

                                // Live Route Stepper
                                Row(
                                  children: [
                                    _buildRouteStep(
                                      'Dairy Depot',
                                      '05:45 AM',
                                      true,
                                      true,
                                    ),
                                    _buildStepLine(true),
                                    _buildRouteStep(
                                      'West Car St',
                                      '06:15 AM',
                                      true,
                                      true,
                                    ),
                                    _buildStepLine(false),
                                    _buildRouteStep(
                                      'Your Door',
                                      '06:30 AM',
                                      false,
                                      false,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),

                                // Call & Details Action
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: _darkBrown,
                                      foregroundColor: const Color(0xFFFFFDF5),
                                      elevation: 0,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 10,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.phone_in_talk_rounded,
                                      size: 16,
                                    ),
                                    label: Text(
                                      'Call Delivery Partner ($_assignedPaalkaran)',
                                      style: GoogleFonts.outfit(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    onPressed: _callPaalkaran,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 28),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // â”€â”€ Floating Top Notification Pill â”€â”€
            Positioned(
              top: MediaQuery.of(context).padding.top + 10,
              left: 16,
              right: 16,
              child: AnimatedSlide(
                offset: _showTopNotice ? Offset.zero : const Offset(0, -1.6),
                duration: const Duration(milliseconds: 380),
                curve: Curves.easeOutBack,
                child: AnimatedOpacity(
                  opacity: _showTopNotice ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 240),
                  child: IgnorePointer(
                    ignoring: !_showTopNotice,
                    child: GestureDetector(
                      onVerticalDragEnd: (details) {
                        if ((details.primaryVelocity ?? 0) < -100) {
                          _dismissTopNotice();
                        }
                      },
                      child: _buildTopNotificationPill(),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // â”€â”€ Quick Action Squircle Button (PhonePe / GPay Style) â”€â”€
  Widget _buildQuickActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      borderRadius: BorderRadius.circular(16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final boxSize = (constraints.maxWidth - 6).clamp(44.0, 54.0);
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: boxSize,
                height: boxSize,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  color: _quickBtnBg,
                  border: Border.all(color: _quickBtnBorder, width: 1.3),
                  boxShadow: [
                    BoxShadow(
                      color: _darkBrown.withValues(alpha: 0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Center(
                  child: Icon(icon, color: _darkBrown, size: boxSize * 0.46),
                ),
              ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: _darkBrown,
                    height: 1.18,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // â”€â”€ Calendar Mini Day Pill â”€â”€
  Widget _buildMiniDayPill(String day, String qty, bool active) {
    return Column(
      children: [
        Text(day, style: GoogleFonts.outfit(fontSize: 10, color: _subText)),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
          decoration: BoxDecoration(
            color: active ? _greenBadgeBg : _amberBadgeBg,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            qty,
            style: GoogleFonts.outfit(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: active ? _greenBadgeText : _amberBadgeText,
            ),
          ),
        ),
      ],
    );
  }

  // â”€â”€ Route Step Widget â”€â”€
  Widget _buildRouteStep(
    String label,
    String time,
    bool isCompleted,
    bool isActive,
  ) {
    return Expanded(
      child: Column(
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isCompleted
                  ? const Color(0xFF2E7D32)
                  : (isActive ? const Color(0xFFB45309) : Colors.white),
              border: Border.all(
                color: isCompleted
                    ? const Color(0xFF2E7D32)
                    : (isActive
                          ? const Color(0xFFB45309)
                          : const Color(0xFFCCCCCC)),
                width: 2,
              ),
            ),
            child: Center(
              child: isCompleted
                  ? const Icon(Icons.check, size: 13, color: Color(0xFFFFFDF5))
                  : (isActive
                        ? Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFFFFFDF5),
                            ),
                          )
                        : null),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: GoogleFonts.outfit(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: _darkBrown,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(time, style: GoogleFonts.outfit(fontSize: 9, color: _subText)),
        ],
      ),
    );
  }

  // â”€â”€ Step Connecting Line â”€â”€
  Widget _buildStepLine(bool isCompleted) {
    return Expanded(
      child: Container(
        height: 2,
        color: isCompleted ? const Color(0xFF2E7D32) : const Color(0xFFE0E0E0),
        margin: const EdgeInsets.only(bottom: 22),
      ),
    );
  }
}

/// Milk-themed animated Loading -> Tick Success popup dialog.
class _MilkSuccessFlowDialog extends StatefulWidget {
  final IconData loadingIcon;
  final String loadingMessage;
  final String successTitle;
  final String successDetail;

  const _MilkSuccessFlowDialog({
    required this.loadingIcon,
    required this.loadingMessage,
    required this.successTitle,
    required this.successDetail,
  });

  @override
  State<_MilkSuccessFlowDialog> createState() => _MilkSuccessFlowDialogState();
}

class _MilkSuccessFlowDialogState extends State<_MilkSuccessFlowDialog> {
  static const Color _surface = Color(0xEAFFFBEA);
  static const Color _darkBrown = Color(0xFF3D2314);
  static const Color _subText = Color(0xFF6E5647);
  static const Color _border = Color(0xFFE8DFC8);

  bool _isSuccess = false;
  Timer? _stageTimer;
  Timer? _closeTimer;

  @override
  void initState() {
    super.initState();
    _stageTimer = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() => _isSuccess = true);
      _closeTimer = Timer(const Duration(milliseconds: 1350), () {
        if (mounted && Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      });
    });
  }

  @override
  void dispose() {
    _stageTimer?.cancel();
    _closeTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: 280,
          margin: const EdgeInsets.symmetric(horizontal: 24),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: _border, width: 1.4),
            boxShadow: [
              BoxShadow(
                color: _darkBrown.withValues(alpha: 0.18),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            switchInCurve: Curves.easeOutBack,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.85, end: 1.0).animate(anim),
                child: child,
              ),
            ),
            child: _isSuccess ? _buildSuccessContent() : _buildLoadingContent(),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingContent() {
    return Column(
      key: const ValueKey('loading'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: _border, width: 1.2),
              ),
            ),
            const SizedBox(
              width: 68,
              height: 68,
              child: CircularProgressIndicator(
                strokeWidth: 3.2,
                color: _darkBrown,
                backgroundColor: Color(0x1F3D2314),
              ),
            ),
            Icon(widget.loadingIcon, color: _darkBrown, size: 28),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          widget.loadingMessage,
          textAlign: TextAlign.center,
          style: GoogleFonts.fraunces(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: _darkBrown,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Syncing with your Paalkaran...',
          textAlign: TextAlign.center,
          style: GoogleFonts.outfit(fontSize: 12, color: _subText),
        ),
      ],
    );
  }

  Widget _buildSuccessContent() {
    return Column(
      key: const ValueKey('success'),
      mainAxisSize: MainAxisSize.min,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.2, end: 1.0),
          duration: const Duration(milliseconds: 520),
          curve: Curves.elasticOut,
          builder: (context, scale, child) =>
              Transform.scale(scale: scale, child: child),
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: _darkBrown, width: 2),
              boxShadow: [
                BoxShadow(
                  color: _darkBrown.withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: const Center(
              child: Icon(Icons.check_rounded, color: _darkBrown, size: 40),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          widget.successTitle,
          textAlign: TextAlign.center,
          style: GoogleFonts.fraunces(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: _darkBrown,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _border),
          ),
          child: Text(
            widget.successDetail,
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _darkBrown,
            ),
          ),
        ),
      ],
    );
  }
}
