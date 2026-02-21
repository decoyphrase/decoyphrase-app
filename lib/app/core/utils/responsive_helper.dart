import 'package:flutter/material.dart';

/// Helper class for responsive layout decisions
class ResponsiveHelper {
  ResponsiveHelper._();

  // Breakpoints
  static const double mobileBreakpoint = 600;
  static const double tabletBreakpoint = 800;
  static const double desktopBreakpoint = 1200;

  /// Check if current layout is mobile
  static bool isMobile(BuildContext context) {
    return MediaQuery.of(context).size.width < tabletBreakpoint;
  }

  /// Check if current layout is tablet
  static bool isTablet(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    return width >= tabletBreakpoint && width < desktopBreakpoint;
  }

  /// Check if current layout is desktop
  static bool isDesktop(BuildContext context) {
    return MediaQuery.of(context).size.width >= tabletBreakpoint;
  }

  /// Get responsive value based on screen size
  static T responsive<T>({
    required BuildContext context,
    required T mobile,
    T? tablet,
    T? desktop,
  }) {
    if (isDesktop(context) && desktop != null) {
      return desktop;
    }
    if (isTablet(context) && tablet != null) {
      return tablet;
    }
    return mobile;
  }

  /// Get sidebar width based on screen size
  static double getSidebarWidth(BuildContext context) {
    return responsive(
      context: context,
      mobile: 0, // Hidden on mobile
      tablet: 200,
      desktop: 250,
    );
  }

  /// Get horizontal padding based on screen size
  static double getHorizontalPadding(BuildContext context) {
    return responsive(context: context, mobile: 16, tablet: 24, desktop: 32);
  }

  /// Get vertical padding based on screen size
  static double getVerticalPadding(BuildContext context) {
    return responsive(context: context, mobile: 16, tablet: 20, desktop: 24);
  }
}
