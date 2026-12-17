import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Centralized colour tokens for the Vanthenda Paalkaran dairy brand.
class DairyColors {
  DairyColors._();

  // Brand surfaces & backgrounds
  static const Color backgroundCream = Color(0xFFFFF5DF);
  static const Color backgroundLight = Color(0xFFFFF5DF);
  static const Color background = Color(0xFFFFF5DF);
  static const Color sheetBackground = Color(0xFFFFFAEE);
  static const Color surface = Color(0xFFFFFAEE);
  static const Color surfaceSolid = Color(0xFFFFFAEE);
  static const Color surfaceMuted = Color(0xFFF6ECD5);

  // Brand primary & text
  static const Color primary = Color(0xFF432815);
  static const Color primaryMedium = Color(0xFF79502C);
  static const Color textMuted = Color(0xFF80664C);
  static const Color goldAccent = Color(0xFFF5DF91);
  static const Color naturalGreen = Color(0xFF417B32);

  // Borders & shadows
  static const Color border = Color(0xFFE4D4B7);
  static const Color borderSubtle = Color(0xFFEEE2CA);
  static const Color cardShadow = Color(0x0A432815);
  static const Color primaryShadow = Color(0x22432815);

  // Shared primary warm chocolate-brown gradient
  static const RadialGradient primaryRadialGradient = RadialGradient(
    colors: [
      Color(0xFF6B4223),
      Color(0xFF51311A),
      Color(0xFF3E2412),
    ],
    stops: [0.0, 0.58, 1.0],
    center: Alignment.topLeft,
    radius: 1.35,
  );

  // Semantic billing & delivery statuses
  static const Color paidBg = Color(0xFFDEEDD5);
  static const Color paidFg = Color(0xFF417B32);

  static const Color pendingBg = Color(0xFFFBF0DE);
  static const Color pendingFg = Color(0xFF8C4A10);

  static const Color partialBg = Color(0xFFFFF3CD);
  static const Color partialFg = Color(0xFF8F5600);

  static const Color errorBg = Color(0xFFFFEBEE);
  static const Color errorFg = Color(0xFFC62828);
}

/// Centralized spacing, radii and touch-target tokens (4/8 dp grid).
class DairySpacing {
  DairySpacing._();

  static const double xxs = 2.0;
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double screenMargin = 16.0;
  static const double lg = 20.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;

  static const double cardRadius = 14.0;
  static const double controlRadius = 12.0;
  static const double pillRadius = 8.0;
  static const double cardGap = 10.0;

  static const double backgroundTextureOpacity = 0.04;
  static const double minTouchTarget = 48.0;
  static const double tabletBreakpoint = 600.0;
}

/// Centralized typography helpers preserving brand headings and tabular numbers.
class DairyTypography {
  DairyTypography._();

  static TextStyle heading({
    double fontSize = 20,
    FontWeight fontWeight = FontWeight.w700,
    Color color = DairyColors.primary,
    double? letterSpacing,
  }) {
    return GoogleFonts.fraunces(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle body({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w500,
    Color color = DairyColors.primary,
    double? height,
  }) {
    return GoogleFonts.outfit(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
    );
  }

  /// Readable tabular numerical typography for monetary values and quantities.
  static TextStyle money({
    double fontSize = 16,
    FontWeight fontWeight = FontWeight.w700,
    Color color = DairyColors.primary,
  }) {
    return GoogleFonts.outfit(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}
