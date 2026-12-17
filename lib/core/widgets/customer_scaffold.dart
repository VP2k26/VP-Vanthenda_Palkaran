import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../routing/app_routes.dart';
import 'gradient_background.dart';

/// A standardised Scaffold for Customer Portal secondary screens.
/// Provides the warm-cream GradientBackground, brand-consistent curved AppBar,
/// and smooth back navigation — matching the app's traditional dairy design system.
class CustomerScaffold extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? titleWidget;
  final IconData? titleIcon;
  final Widget body;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final List<Widget>? actions;
  final bool showBackButton;
  final bool transparentBackButton;
  final bool transparentAppBar;
  final VoidCallback? onBack;

  // Brand palette (mirrors customer & dashboard design system)
  static const Color _dark = Color(0xFF3D2314);
  static const Color _mid = Color(0xFF5A3E2B);
  static const Color _gold = Color(0xFFFFF3AB);
  static const Color _border = Color(0xFFF0DFB2);

  const CustomerScaffold({
    super.key,
    required this.title,
    required this.body,
    this.subtitle,
    this.titleWidget,
    this.titleIcon,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.actions,
    this.showBackButton = true,
    this.transparentBackButton = false,
    this.transparentAppBar = true,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    // Make status bar icons dark (readable on warm cream)
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ));

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: false,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: bottomNavigationBar,
      body: GradientBackground(
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              // ── Brand App Bar ─────────────────────────────────────────
              Container(
                width: double.infinity,
                padding: EdgeInsets.only(
                  top: MediaQuery.of(context).padding.top + 6,
                  bottom: 10,
                  left: 16,
                  right: 16,
                ),
                decoration: transparentAppBar
                    ? null
                    : BoxDecoration(
                        color: _gold.withValues(alpha: 0.55),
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
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Back button
                    if (showBackButton) ...[
                      InkWell(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          if (onBack != null) {
                            onBack!();
                          } else if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go(AppRoutes.customerHome);
                          }
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: transparentBackButton
                                ? Colors.transparent
                                : Colors.white,
                            shape: BoxShape.circle,
                            border: transparentBackButton
                                ? Border.all(
                                    color: _dark.withValues(alpha: 0.45),
                                    width: 1.2,
                                  )
                                : null,
                            boxShadow: transparentBackButton
                                ? null
                                : const [
                                    BoxShadow(
                                      color: Color(0x12000000),
                                      blurRadius: 6,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.arrow_back_rounded,
                              color: _dark,
                              size: 20,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],

                    // Icon badge (optional)
                    if (titleIcon != null) ...[
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: _gold.withValues(alpha: 0.95),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _border.withValues(alpha: 0.9),
                            width: 1.2,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x0C000000),
                              blurRadius: 4,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Icon(titleIcon, color: _dark, size: 20),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],

                    // Title + subtitle
                    Expanded(
                      child: titleWidget ??
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                title,
                                style: GoogleFonts.fraunces(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: _dark,
                                  letterSpacing: -0.2,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (subtitle != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  subtitle!,
                                  style: GoogleFonts.outfit(
                                    fontSize: 12,
                                    color: _mid,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ],
                          ),
                    ),

                    // Action buttons
                    if (actions != null) ...[
                      const SizedBox(width: 8),
                      ...actions!,
                    ],
                  ],
                ),
              ),

              // ── Screen body ───────────────────────────────────────────
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }
}
