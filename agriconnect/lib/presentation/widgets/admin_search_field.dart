import 'package:flutter/material.dart';
import '../../core/constants/responsive.dart';

/// Standardized search field widget for admin screens
/// Consistent styling across all admin pages
class AdminSearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onClear;
  final bool autofocus;
  final bool isLoading;

  const AdminSearchField({
    super.key,
    required this.controller,
    this.hintText = 'Search...',
    this.onChanged,
    this.onClear,
    this.autofocus = false,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return TextField(
      controller: controller,
      autofocus: autofocus,
      onChanged: onChanged,
      style: theme.textTheme.bodyMedium?.copyWith(
        fontSize: ResponsiveBreakpoints.textSizeBody,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: TextStyle(
          color: theme.colorScheme.onSurfaceVariant.withOpacity(0.6),
          fontSize: ResponsiveBreakpoints.textSizeBody,
        ),
        prefixIcon: Icon(
          Icons.search,
          size: ResponsiveBreakpoints.iconSizeSmall,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        suffixIcon: isLoading
            ? Padding(
                padding: const EdgeInsets.all(12.0),
                child: SizedBox(
                  width: ResponsiveBreakpoints.iconSizeSmall,
                  height: ResponsiveBreakpoints.iconSizeSmall,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: theme.colorScheme.primary,
                  ),
                ),
              )
            : controller.text.isNotEmpty
                ? IconButton(
                    icon: Icon(
                      Icons.clear,
                      size: ResponsiveBreakpoints.iconSizeSmall,
                    ),
                    onPressed: onClear ??
                        () {
                          controller.clear();
                          onChanged?.call('');
                        },
                    tooltip: 'Clear search',
                  )
                : null,
        filled: true,
        fillColor: theme.colorScheme.surfaceContainerHighest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(
            ResponsiveBreakpoints.borderRadiusMedium,
          ),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
    );
  }
}
