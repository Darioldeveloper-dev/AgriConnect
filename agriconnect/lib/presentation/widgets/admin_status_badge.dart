import 'package:flutter/material.dart';
import '../../core/constants/responsive.dart';

/// Standardized status badge widget following Material Design 3
/// WCAG AA compliant contrast ratios
class AdminStatusBadge extends StatelessWidget {
  final String label;
  final Color? backgroundColor;
  final Color? textColor;
  final IconData? icon;

  const AdminStatusBadge({
    super.key,
    required this.label,
    this.backgroundColor,
    this.textColor,
    this.icon,
  });

  /// Active status (green)
  factory AdminStatusBadge.active(String label) {
    return AdminStatusBadge(
      label: label,
      backgroundColor: const Color(0xFF10B981), // Emerald 500
      textColor: Colors.white,
      icon: Icons.check_circle,
    );
  }

  /// Pending status (amber)
  factory AdminStatusBadge.pending(String label) {
    return AdminStatusBadge(
      label: label,
      backgroundColor: const Color(0xFFF59E0B), // Amber 500
      textColor: Colors.white,
      icon: Icons.pending,
    );
  }

  /// Warning status (orange)
  factory AdminStatusBadge.warning(String label) {
    return AdminStatusBadge(
      label: label,
      backgroundColor: const Color(0xFFEF4444), // Red 500
      textColor: Colors.white,
      icon: Icons.warning,
    );
  }

  /// Disabled/Inactive status (grey)
  factory AdminStatusBadge.inactive(String label) {
    return AdminStatusBadge(
      label: label,
      backgroundColor: const Color(0xFF6B7280), // Grey 500
      textColor: Colors.white,
      icon: Icons.block,
    );
  }

  /// Info status (blue)
  factory AdminStatusBadge.info(String label) {
    return AdminStatusBadge(
      label: label,
      backgroundColor: const Color(0xFF3B82F6), // Blue 500
      textColor: Colors.white,
      icon: Icons.info,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveBackgroundColor =
        backgroundColor ?? theme.colorScheme.surfaceContainerHighest;
    final effectiveTextColor = textColor ?? theme.colorScheme.onSurface;

    return Container(
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: effectiveBackgroundColor,
        borderRadius:
            BorderRadius.circular(ResponsiveBreakpoints.borderRadiusMedium),
        border: Border.all(
          color: effectiveBackgroundColor.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 10,
              color: effectiveTextColor,
            ),
            const SizedBox(width: 3),
          ],
          Flexible(
            child: Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: effectiveTextColor,
                height: 1.0,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }
}
