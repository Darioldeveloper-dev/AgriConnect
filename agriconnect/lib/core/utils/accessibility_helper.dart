import 'package:flutter/material.dart';

/// Enhanced semantic labels for accessibility
/// Provides screen reader support and WCAG 2.1 compliance
class AccessibilityHelper {
  /// Add semantic label to button
  static Widget semanticButton({
    required Widget child,
    required String label,
    String? hint,
    VoidCallback? onTap,
  }) {
    return Semantics(
      button: true,
      label: label,
      hint: hint,
      enabled: onTap != null,
      child: GestureDetector(
        onTap: onTap,
        child: child,
      ),
    );
  }

  /// Add semantic label to image
  static Widget semanticImage({
    required Widget child,
    required String label,
    bool isDecorative = false,
  }) {
    if (isDecorative) {
      return ExcludeSemantics(child: child);
    }
    return Semantics(
      image: true,
      label: label,
      child: child,
    );
  }

  /// Add semantic label to link
  static Widget semanticLink({
    required Widget child,
    required String label,
    String? hint,
    VoidCallback? onTap,
  }) {
    return Semantics(
      link: true,
      label: label,
      hint: hint,
      enabled: onTap != null,
      child: GestureDetector(
        onTap: onTap,
        child: child,
      ),
    );
  }

  /// Add semantic label to form field
  static Widget semanticTextField({
    required Widget child,
    required String label,
    String? hint,
    String? value,
    bool isRequired = false,
  }) {
    return Semantics(
      textField: true,
      label: label,
      hint: hint,
      value: value,
      child: child,
    );
  }

  /// Add semantic label to heading
  static Widget semanticHeading({
    required Widget child,
    required String label,
    int level = 1, // 1-6 (h1-h6)
  }) {
    return Semantics(
      header: true,
      label: label,
      child: child,
    );
  }

  /// Announce message to screen reader
  static void announce(BuildContext context, String message) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(milliseconds: 100),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
    );
  }

  /// Check if high contrast mode is enabled
  static bool isHighContrast(BuildContext context) {
    return MediaQuery.of(context).highContrast;
  }

  /// Get accessible color for text based on background
  static Color getAccessibleTextColor(Color backgroundColor) {
    final luminance = backgroundColor.computeLuminance();
    return luminance > 0.5 ? Colors.black : Colors.white;
  }

  /// Verify color contrast ratio (WCAG 2.1 AA = 4.5:1, AAA = 7:1)
  static double getContrastRatio(Color foreground, Color background) {
    final l1 = foreground.computeLuminance();
    final l2 = background.computeLuminance();
    final lighter = l1 > l2 ? l1 : l2;
    final darker = l1 > l2 ? l2 : l1;
    return (lighter + 0.05) / (darker + 0.05);
  }

  /// Check if color contrast meets WCAG AA (4.5:1)
  static bool meetsWCAGAA(Color foreground, Color background) {
    return getContrastRatio(foreground, background) >= 4.5;
  }

  /// Check if color contrast meets WCAG AAA (7:1)
  static bool meetsWCAGAAA(Color foreground, Color background) {
    return getContrastRatio(foreground, background) >= 7.0;
  }

  /// Add focus indicator for keyboard navigation
  static Widget focusIndicator({
    required Widget child,
    required FocusNode focusNode,
    Color? focusColor,
  }) {
    return Focus(
      focusNode: focusNode,
      child: Builder(
        builder: (context) {
          final isFocused = focusNode.hasFocus;
          return Container(
            decoration: isFocused
                ? BoxDecoration(
                    border: Border.all(
                      color: focusColor ?? Theme.of(context).colorScheme.primary,
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  )
                : null,
            child: child,
          );
        },
      ),
    );
  }

  /// Add tooltip for better understanding
  static Widget withTooltip({
    required Widget child,
    required String message,
    TooltipTriggerMode? triggerMode,
  }) {
    return Tooltip(
      message: message,
      triggerMode: triggerMode ?? TooltipTriggerMode.longPress,
      child: child,
    );
  }
}
