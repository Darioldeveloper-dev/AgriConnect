/// Responsive breakpoints and utilities
/// Following Material Design 3 and industry standards for adaptive layouts
class ResponsiveBreakpoints {
  // Standard breakpoints (following Material Design 3 guidelines)
  static const double mobile = 600;
  static const double tablet = 1024;
  static const double desktop = 1600;

  // Maximum width for centered content (follows industry standard)
  static const double maxContentWidth = 1400;

  // Padding values (responsive)
  static const double paddingMobile = 16.0;
  static const double paddingTablet = 20.0;
  static const double paddingDesktop = 24.0;

  // Card spacing
  static const double cardSpacingMobile = 12.0;
  static const double cardSpacingTablet = 16.0;
  static const double cardSpacingDesktop = 20.0;

  // Minimum touch target size (WCAG 2.1 AA standard)
  static const double minTouchTarget = 48.0;

  // Grid settings
  static const double gridMaxCrossAxisExtent = 400.0;
  static const double gridChildAspectRatio = 0.75; // Standard card ratio

  // Border radius (following Material 3)
  static const double borderRadiusSmall = 8.0;
  static const double borderRadiusMedium = 12.0;
  static const double borderRadiusLarge = 16.0;

  // Elevation/Shadow (Material 3 guidelines)
  static const double elevationLow = 2.0;
  static const double elevationMedium = 4.0;
  static const double elevationHigh = 8.0;

  // Animation durations (Material motion)
  static const Duration animationFast = Duration(milliseconds: 200);
  static const Duration animationStandard = Duration(milliseconds: 300);
  static const Duration animationSlow = Duration(milliseconds: 400);

  // Text sizes
  static const double textSizeSmall = 12.0;
  static const double textSizeBody = 14.0;
  static const double textSizeSubtitle = 16.0;
  static const double textSizeTitle = 18.0;
  static const double textSizeHeading = 24.0;

  // Icon sizes
  static const double iconSizeSmall = 20.0;
  static const double iconSizeStandard = 24.0;
  static const double iconSizeLarge = 32.0;
  static const double iconSizeHuge = 64.0;
}

/// Helper class for responsive sizing
class ResponsiveHelper {
  /// Check if screen is mobile
  static bool isMobile(double width) => width < ResponsiveBreakpoints.mobile;

  /// Check if screen is tablet
  static bool isTablet(double width) =>
      width >= ResponsiveBreakpoints.mobile &&
      width < ResponsiveBreakpoints.tablet;

  /// Check if screen is desktop
  static bool isDesktop(double width) =>
      width >= ResponsiveBreakpoints.tablet &&
      width < ResponsiveBreakpoints.desktop;

  /// Check if screen is wide desktop
  static bool isWideDesktop(double width) =>
      width >= ResponsiveBreakpoints.desktop;

  /// Get responsive padding
  static double getPadding(double width) {
    if (isMobile(width)) return ResponsiveBreakpoints.paddingMobile;
    if (isTablet(width)) return ResponsiveBreakpoints.paddingTablet;
    return ResponsiveBreakpoints.paddingDesktop;
  }

  /// Get responsive card spacing
  static double getCardSpacing(double width) {
    if (isMobile(width)) return ResponsiveBreakpoints.cardSpacingMobile;
    if (isTablet(width)) return ResponsiveBreakpoints.cardSpacingTablet;
    return ResponsiveBreakpoints.cardSpacingDesktop;
  }

  /// Get responsive grid columns
  static int getGridColumns(double width) {
    if (isMobile(width)) return 1;
    if (isTablet(width)) return 2;
    if (isDesktop(width)) return 3;
    return 4; // Wide desktop
  }

  /// Get responsive grid columns for stats cards
  static int getStatsGridColumns(double width) {
    if (isMobile(width)) return 2; // 2 columns on mobile
    if (isTablet(width)) return 4; // 4 columns on tablet
    return 4; // 4 columns on desktop
  }

  /// Constrain width to max content width
  static double constrainWidth(double width) {
    return width > ResponsiveBreakpoints.maxContentWidth
        ? ResponsiveBreakpoints.maxContentWidth
        : width;
  }
}
