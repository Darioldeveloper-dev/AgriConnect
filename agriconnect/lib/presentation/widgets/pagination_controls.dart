import 'package:flutter/material.dart';
import '../../core/constants/responsive.dart';

/// Reusable pagination controls widget
/// Shows page info and navigation buttons
/// Adapts to mobile with simplified controls
/// Supports compact mode for very small screens (<400px)
class PaginationControls extends StatelessWidget {
  final int currentPage;
  final int totalItems;
  final int itemsPerPage;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final bool isMobile;

  const PaginationControls({
    super.key,
    required this.currentPage,
    required this.totalItems,
    this.itemsPerPage = 50,
    this.onPrevious,
    this.onNext,
    this.isMobile = false,
  });

  int get totalPages => (totalItems / itemsPerPage).ceil();
  int get startItem => totalItems == 0 ? 0 : (currentPage - 1) * itemsPerPage + 1;
  int get endItem {
    final end = currentPage * itemsPerPage;
    return end > totalItems ? totalItems : end;
  }
  bool get hasPrevious => currentPage > 1;
  bool get hasNext => currentPage < totalPages;

  @override
  Widget build(BuildContext context) {
    if (totalItems == 0) {
      return const SizedBox.shrink();
    }

    // Use LayoutBuilder to get actual width and determine compact mode
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;
        final isCompact = availableWidth < 400;

        if (isMobile) {
          return _buildMobileControls(context, isCompact);
        }

        return _buildDesktopControls(context);
      },
    );
  }

  Widget _buildMobileControls(BuildContext context, bool isCompact) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      padding: EdgeInsets.all(isCompact ? 12 : ResponsiveBreakpoints.paddingMobile),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(ResponsiveBreakpoints.borderRadiusMedium),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withOpacity(0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Info text - wraps gracefully or truncates on very small screens
          Flexible(
            child: Text(
              isCompact 
                  ? '$startItem-$endItem of $totalItems'
                  : 'Showing $startItem-$endItem of $totalItems',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontSize: 13,
              ),
            ),
          ),
          SizedBox(height: isCompact ? 8 : ResponsiveBreakpoints.cardSpacingMobile),
          // Navigation buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Previous button
              Expanded(
                child: isCompact
                    ? _buildCompactButton(
                        context: context,
                        onPressed: hasPrevious ? onPrevious : null,
                        icon: Icons.chevron_left,
                        tooltip: 'Previous page',
                        isPrimary: false,
                      )
                    : OutlinedButton.icon(
                        onPressed: hasPrevious ? onPrevious : null,
                        icon: const Icon(Icons.chevron_left, 
                          size: ResponsiveBreakpoints.iconSizeSmall),
                        label: const Text('Previous'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: Size.fromHeight(ResponsiveBreakpoints.minTouchTarget),
                          side: BorderSide(color: colorScheme.outline),
                        ),
                      ),
              ),
              SizedBox(width: isCompact ? 8 : ResponsiveBreakpoints.cardSpacingMobile),
              // Next button
              Expanded(
                child: isCompact
                    ? _buildCompactButton(
                        context: context,
                        onPressed: hasNext ? onNext : null,
                        icon: Icons.chevron_right,
                        tooltip: 'Next page',
                        isPrimary: true,
                      )
                    : FilledButton.icon(
                        onPressed: hasNext ? onNext : null,
                        icon: const Icon(Icons.chevron_right,
                          size: ResponsiveBreakpoints.iconSizeSmall),
                        label: const Text('Next'),
                        style: FilledButton.styleFrom(
                          minimumSize: Size.fromHeight(ResponsiveBreakpoints.minTouchTarget),
                        ),
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Builds compact icon-only button for very small screens
  Widget _buildCompactButton({
    required BuildContext context,
    required VoidCallback? onPressed,
    required IconData icon,
    required String tooltip,
    required bool isPrimary,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SizedBox(
      height: ResponsiveBreakpoints.minTouchTarget,
      child: isPrimary
          ? FilledButton(
              onPressed: onPressed,
              style: FilledButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.fromHeight(ResponsiveBreakpoints.minTouchTarget),
              ),
              child: Icon(icon, size: ResponsiveBreakpoints.iconSizeStandard),
            )
          : OutlinedButton(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.zero,
                side: BorderSide(color: colorScheme.outline),
                minimumSize: Size.fromHeight(ResponsiveBreakpoints.minTouchTarget),
              ),
              child: Icon(icon, size: ResponsiveBreakpoints.iconSizeStandard),
            ),
    );
  }

  Widget _buildDesktopControls(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: ResponsiveBreakpoints.paddingTablet,
        vertical: ResponsiveBreakpoints.paddingMobile,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(ResponsiveBreakpoints.borderRadiusMedium),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withOpacity(0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              'Showing $startItem-$endItem of $totalItems items',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontSize: ResponsiveBreakpoints.textSizeBody,
              ),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Page $currentPage of $totalPages',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                  fontSize: ResponsiveBreakpoints.textSizeBody,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(width: 16),
              SizedBox(
                width: ResponsiveBreakpoints.minTouchTarget,
                height: ResponsiveBreakpoints.minTouchTarget,
                child: IconButton(
                  onPressed: hasPrevious ? onPrevious : null,
                  icon: const Icon(Icons.chevron_left),
                  tooltip: 'Previous page',
                  iconSize: ResponsiveBreakpoints.iconSizeStandard,
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: ResponsiveBreakpoints.minTouchTarget,
                height: ResponsiveBreakpoints.minTouchTarget,
                child: IconButton(
                  onPressed: hasNext ? onNext : null,
                  icon: const Icon(Icons.chevron_right),
                  tooltip: 'Next page',
                  iconSize: ResponsiveBreakpoints.iconSizeStandard,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
