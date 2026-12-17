import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../core/theme/dairy_design_tokens.dart';

/// Compact Modern Heritage header displaying the complete brand name without
/// unnecessary truncation, plus accessible 48dp notification & menu actions.
class AppHeader extends StatelessWidget {
  final String brandName;
  final String subtitle;
  final bool hasUnreadNotifications;
  final VoidCallback onNotificationsTap;
  final VoidCallback onMenuTap;

  const AppHeader({
    super.key,
    required this.brandName,
    this.subtitle = 'VENDOR DASHBOARD',
    this.hasUnreadNotifications = true,
    required this.onNotificationsTap,
    required this.onMenuTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        DairySpacing.screenMargin,
        DairySpacing.sm,
        DairySpacing.sm,
        DairySpacing.sm,
      ),
      decoration: BoxDecoration(
        color: DairyColors.goldAccent.withValues(alpha: 0.45),
        border: Border(
          bottom: BorderSide(
            color: DairyColors.border.withValues(alpha: 0.9),
            width: 1,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: DairyColors.primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person_rounded,
              color: DairyColors.surfaceSolid,
              size: 20,
            ),
          ),
          const SizedBox(width: DairySpacing.sm + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  brandName,
                  softWrap: true,
                  style: DairyTypography.heading(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DairyTypography.body(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: DairyColors.textMuted,
                  ).copyWith(letterSpacing: 0.8),
                ),
              ],
            ),
          ),
          Semantics(
            button: true,
            label: 'Notifications',
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                IconButton(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    onNotificationsTap();
                  },
                  constraints: const BoxConstraints(
                    minWidth: DairySpacing.minTouchTarget,
                    minHeight: DairySpacing.minTouchTarget,
                  ),
                  icon: const Icon(
                    Icons.notifications_outlined,
                    color: DairyColors.primary,
                    size: 22,
                  ),
                ),
                if (hasUnreadNotifications)
                  Positioned(
                    top: 11,
                    right: 11,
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
          ),
          Semantics(
            button: true,
            label: 'Open menu',
            child: IconButton(
              onPressed: () {
                HapticFeedback.selectionClick();
                onMenuTap();
              },
              constraints: const BoxConstraints(
                minWidth: DairySpacing.minTouchTarget,
                minHeight: DairySpacing.minTouchTarget,
              ),
              icon: const Icon(
                Icons.more_vert_rounded,
                color: DairyColors.primary,
                size: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Photo-realistic Modern Heritage hero banner header for the Manager Dashboard,
/// using `assets/images/backgrouund.png` with a curved cream wave transition.
class DashboardHeroHeader extends StatelessWidget {
  final String brandName;
  final String subtitle;
  final bool hasUnreadNotifications;
  final VoidCallback onNotificationsTap;
  final VoidCallback onMenuTap;

  const DashboardHeroHeader({
    super.key,
    required this.brandName,
    this.subtitle = 'VENDOR DASHBOARD',
    this.hasUnreadNotifications = true,
    required this.onNotificationsTap,
    required this.onMenuTap,
  });

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    const bannerHeight = 192.0;

    return SizedBox(
      width: double.infinity,
      height: topPad + bannerHeight,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Layer 1: Meadow & Milk Cans panorama aligned to frame sun + cans
          Positioned(
            top: topPad + 16,
            left: 0,
            right: 0,
            bottom: 14,
            child: IgnorePointer(
              child: Image.asset(
                'assets/images/backgrouund.png',
                fit: BoxFit.cover,
                alignment: const Alignment(0.45, 0.92),
              ),
            ),
          ),
          // Layer 2: Seamless warm cream top fade (#FFF5DF)
          IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.32, 0.55, 1.0],
                  colors: [
                    DairyColors.backgroundCream,
                    DairyColors.backgroundCream.withValues(alpha: 0.88),
                    Colors.transparent,
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          // Layer 3 & 4: Curved cream transition into #FFF5DF background
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _LayeredWavePainter()),
            ),
          ),
          // Layer 5: Header controls aligned inside safe top area
          Positioned(
            top: topPad + 4,
            left: DairySpacing.screenMargin,
            right: DairySpacing.sm,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: const BoxDecoration(
                    color: DairyColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    color: DairyColors.surfaceSolid,
                    size: 20,
                  ),
                ),
                Container(
                  width: 1,
                  height: 32,
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  color: DairyColors.primary.withValues(alpha: 0.22),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SvgPicture.asset(
                        'assets/svg_file/cowlogo.svg',
                        height: 32,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          brandName,
                          maxLines: 1,
                          softWrap: false,
                          style: DairyTypography.heading(
                            fontSize: 17.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: DairyTypography.body(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: DairyColors.primary.withValues(alpha: 0.75),
                        ).copyWith(letterSpacing: 0.9),
                      ),
                    ],
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Notifications',
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      IconButton(
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          onNotificationsTap();
                        },
                        constraints: const BoxConstraints(
                          minWidth: DairySpacing.minTouchTarget,
                          minHeight: DairySpacing.minTouchTarget,
                        ),
                        icon: const Icon(
                          Icons.notifications_outlined,
                          color: DairyColors.primary,
                          size: 22,
                        ),
                      ),
                      if (hasUnreadNotifications)
                        Positioned(
                          top: 11,
                          right: 11,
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
                ),
                Semantics(
                  button: true,
                  label: 'Open menu',
                  child: IconButton(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      onMenuTap();
                    },
                    constraints: const BoxConstraints(
                      minWidth: DairySpacing.minTouchTarget,
                      minHeight: DairySpacing.minTouchTarget,
                    ),
                    icon: const Icon(
                      Icons.more_vert_rounded,
                      color: DairyColors.primary,
                      size: 22,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Layer 6: "Today's overview" integrated cleanly on the cream wave
          Positioned(
            left: DairySpacing.screenMargin,
            right: 96,
            bottom: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "Today's overview",
                  style: DairyTypography.heading(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  'Your daily milk delivery operations',
                  softWrap: true,
                  style: DairyTypography.body(
                    fontSize: 12,
                    color: DairyColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LayeredWavePainter extends CustomPainter {
  const _LayeredWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Back wave layer
    final backWave = Path()
      ..moveTo(0, h - 68)
      ..quadraticBezierTo(w * 0.25, h - 80, w * 0.56, h - 50)
      ..quadraticBezierTo(w * 0.80, h - 28, w, h - 18)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      backWave,
      Paint()..color = const Color(0xFFE7E2BE).withValues(alpha: 0.65),
    );

    // Foreground cream wave blending seamlessly into GradientBackground below
    final frontWave = Path()
      ..moveTo(0, h - 58)
      ..quadraticBezierTo(w * 0.25, h - 70, w * 0.54, h - 42)
      ..quadraticBezierTo(w * 0.78, h - 18, w, h - 10)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    final wavePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: const [0.0, 0.45, 0.72, 0.88, 1.0],
        colors: [
          const Color(0xFFFFFBF0).withValues(alpha: 0.96),
          const Color(0xFFFFFBF0).withValues(alpha: 0.96),
          const Color(0xFFFFF8DC).withValues(alpha: 0.95),
          const Color(0xFFFFF8DC).withValues(alpha: 0.80),
          const Color(0xFFFFF8DC).withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, h - 70, w, 70));
    canvas.drawPath(frontWave, wavePaint);

    // Subtle green grass accent under subtitle
    final blade = Path()
      ..moveTo(w * 0.54, h - 3)
      ..quadraticBezierTo(w * 0.60, h - 8, w * 0.66, h - 4)
      ..quadraticBezierTo(w * 0.60, h - 5, w * 0.54, h - 3)
      ..close();
    canvas.drawPath(blade, Paint()..color = DairyColors.naturalGreen);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Section header with traditional serif title, optional subtitle and optional action link.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: DairyTypography.heading(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: DairyTypography.body(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                    color: DairyColors.textMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (actionLabel != null && onActionTap != null)
          ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: DairySpacing.minTouchTarget,
            ),
            child: TextButton(
              onPressed: () {
                HapticFeedback.selectionClick();
                onActionTap!();
              },
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: DairySpacing.sm,
                ),
                foregroundColor: DairyColors.primaryMedium,
              ),
              child: Text(
                actionLabel!,
                style: DairyTypography.body(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: DairyColors.primaryMedium,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Compact dark-brown primary card for Today's Dispatch Target.
class DispatchProgressCard extends StatelessWidget {
  final double deliveredLiters;
  final double targetLiters;
  final VoidCallback onViewRoute;

  const DispatchProgressCard({
    super.key,
    required this.deliveredLiters,
    required this.targetLiters,
    required this.onViewRoute,
  });

  String _formatLiters(double value) {
    if (value == value.roundToDouble()) {
      return value.toStringAsFixed(0);
    }
    return value.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final safeTarget = targetLiters > 0 ? targetLiters : 0.0;
    final progress = safeTarget > 0
        ? (deliveredLiters / safeTarget).clamp(0.0, 1.0)
        : 0.0;
    final remaining = (safeTarget - deliveredLiters).clamp(
      0.0,
      double.infinity,
    );
    final percentValue = progress * 100.0;
    final percentText = percentValue == percentValue.roundToDouble()
        ? '${percentValue.toStringAsFixed(0)}%'
        : '${percentValue.toStringAsFixed(1)}%';

    final bool isCompleted = safeTarget > 0 && deliveredLiters >= safeTarget;
    final String statusLabel = isCompleted
        ? 'Completed'
        : deliveredLiters <= 0
        ? 'Not started'
        : 'In progress';

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: DairyColors.primaryRadialGradient,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(
              color: DairyColors.primaryShadow,
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Decorative cream-white milk wave along bottom-right edge
            Positioned(
              right: 0,
              bottom: 0,
              width: 150,
              height: 22,
              child: IgnorePointer(
                child: CustomPaint(painter: _DispatchMilkWavePainter()),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title & Status badge
                      Row(
                        children: [
                          const Icon(
                            Icons.local_drink_outlined,
                            size: 18,
                            color: DairyColors.goldAccent,
                          ),
                          const SizedBox(width: DairySpacing.sm),
                          Expanded(
                            child: Text(
                              'Morning dispatch',
                              style: DairyTypography.body(
                                color: Colors.white.withValues(alpha: 0.92),
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: DairySpacing.sm),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: isCompleted
                                  ? DairyColors.paidBg
                                  : const Color(0xFF6D8328),
                              borderRadius: BorderRadius.circular(
                                DairySpacing.pillRadius,
                              ),
                            ),
                            child: Text(
                              statusLabel,
                              style: DairyTypography.body(
                                color: isCompleted
                                    ? DairyColors.paidFg
                                    : Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Delivered / Target & Completion %
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Expanded(
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: '${_formatLiters(deliveredLiters)}L',
                                    style: DairyTypography.money(
                                      color: Colors.white,
                                      fontSize: 25,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  TextSpan(
                                    text: ' / ${_formatLiters(safeTarget)} L',
                                    style: DairyTypography.money(
                                      color: Colors.white.withValues(
                                        alpha: 0.78,
                                      ),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: DairySpacing.sm),
                          Text(
                            percentText,
                            style: DairyTypography.money(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Read-only linear progress bar
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 7,
                          backgroundColor: Colors.white.withValues(alpha: 0.18),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            isCompleted
                                ? const Color(0xFF81C784)
                                : DairyColors.goldAccent,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),

                      // Delivered & Remaining at opposite ends
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${_formatLiters(deliveredLiters)} L delivered',
                              style: DairyTypography.money(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              '${_formatLiters(remaining)} L remaining',
                              textAlign: TextAlign.end,
                              style: DairyTypography.money(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontSize: 11.5,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Inset horizontal divider
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Divider(
                    height: 1,
                    color: Colors.white.withValues(alpha: 0.16),
                  ),
                ),
                InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onViewRoute();
                  },
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(18),
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: DairySpacing.minTouchTarget,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.map_outlined,
                            size: 18,
                            color: DairyColors.goldAccent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'View delivery route',
                              style: DairyTypography.body(
                                color: Colors.white.withValues(alpha: 0.94),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            size: 18,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact operational metric card for Today's Revenue and Pending Routes.
class DashboardMetricCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String caption;
  final VoidCallback? onTap;

  const DashboardMetricCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.caption,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = ClipRRect(
      borderRadius: BorderRadius.circular(DairySpacing.cardRadius),
      child: Container(
        decoration: BoxDecoration(
          color: DairyColors.surface,
          borderRadius: BorderRadius.circular(DairySpacing.cardRadius),
          border: Border.all(color: DairyColors.border, width: 1),
          boxShadow: const [
            BoxShadow(
              color: DairyColors.cardShadow,
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: 0,
              bottom: 0,
              width: 84,
              height: 28,
              child: CustomPaint(painter: _MetricGreenWavePainter()),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: DairyColors.goldAccent.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 22, color: DairyColors.primary),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          label,
                          softWrap: true,
                          style: DairyTypography.body(
                            color: DairyColors.primaryMedium,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          value,
                          style: DairyTypography.money(
                            color: DairyColors.primary,
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    if (onTap == null) return content;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap!();
        },
        borderRadius: BorderRadius.circular(DairySpacing.cardRadius),
        child: content,
      ),
    );
  }
}

enum DeliveryItemStatus { delivered, pending, paused }

/// Subtle status pill for delivery rows.
class DeliveryStatusBadge extends StatelessWidget {
  final DeliveryItemStatus status;

  const DeliveryStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, icon, bg, fg) = switch (status) {
      DeliveryItemStatus.delivered => (
        'Delivered',
        Icons.check_rounded,
        DairyColors.paidBg,
        DairyColors.paidFg,
      ),
      DeliveryItemStatus.pending => (
        'Pending',
        Icons.schedule_rounded,
        DairyColors.pendingBg,
        DairyColors.pendingFg,
      ),
      DeliveryItemStatus.paused => (
        'Paused',
        Icons.pause_rounded,
        DairyColors.surfaceMuted,
        DairyColors.textMuted,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(DairySpacing.pillRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 3),
          Text(
            label,
            maxLines: 1,
            softWrap: false,
            style: DairyTypography.body(
              color: fg,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact grouped row for Recent Deliveries.
class DeliveryListItem extends StatelessWidget {
  final String customerName;
  final String milkType;
  final String quantityText;
  final String timeText;
  final DeliveryItemStatus status;

  const DeliveryListItem({
    super.key,
    required this.customerName,
    required this.milkType,
    required this.quantityText,
    required this.timeText,
    required this.status,
  });

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: DairyColors.surfaceMuted,
              shape: BoxShape.circle,
              border: Border.all(color: DairyColors.border, width: 1),
            ),
            alignment: Alignment.center,
            child: Text(
              _initials(customerName),
              style: DairyTypography.body(
                color: DairyColors.primary,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: DairySpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  customerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DairyTypography.body(
                    color: DairyColors.primary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$milkType · $timeText',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DairyTypography.body(
                    color: DairyColors.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: DairySpacing.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                quantityText,
                style: DairyTypography.money(
                  color: DairyColors.primary,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              DeliveryStatusBadge(status: status),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricGreenWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final back = Path()
      ..moveTo(w * 0.12, h)
      ..quadraticBezierTo(w * 0.45, h * 0.25, w, h * 0.42)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      back,
      Paint()..color = const Color(0xFFDEEDD5).withValues(alpha: 0.75),
    );
    final front = Path()
      ..moveTo(w * 0.35, h)
      ..quadraticBezierTo(w * 0.65, h * 0.45, w, h * 0.6)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      front,
      Paint()..color = const Color(0xFFC7DFB8).withValues(alpha: 0.75),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DispatchMilkWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final wave = Path()
      ..moveTo(0, h)
      ..quadraticBezierTo(w * 0.35, h * 0.45, w * 0.7, h * 0.25)
      ..quadraticBezierTo(w * 0.88, h * 0.12, w, h * 0.3)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      wave,
      Paint()..color = Colors.white.withValues(alpha: 0.88),
    );
    canvas.drawCircle(
      Offset(w * 0.48, h * 0.28),
      2.2,
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
    canvas.drawCircle(
      Offset(w * 0.62, h * 0.16),
      1.5,
      Paint()..color = Colors.white.withValues(alpha: 0.75),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
