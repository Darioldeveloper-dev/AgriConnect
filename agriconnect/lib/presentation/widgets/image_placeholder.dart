import 'package:flutter/material.dart';

/// Branded image placeholder for AgriConnect
/// Shows during image loading or when image fails to load
class ImagePlaceholder extends StatelessWidget {
  final bool isError;
  final double? size;

  const ImagePlaceholder({
    super.key,
    this.isError = false,
    this.size,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    return Container(
      color: isDark ? Colors.grey[800] : Colors.grey[200],
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isError ? Icons.broken_image_outlined : Icons.agriculture_outlined,
              size: size ?? 48,
              color: isDark ? Colors.grey[600] : Colors.grey[400],
            ),
            if (isError) ...[
              const SizedBox(height: 8),
              Text(
                'Image unavailable',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.grey[600] : Colors.grey[500],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Loading placeholder with subtle animation
class ImageLoadingPlaceholder extends StatelessWidget {
  final double? size;

  const ImageLoadingPlaceholder({
    super.key,
    this.size,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    return Container(
      color: isDark ? Colors.grey[800] : Colors.grey[100],
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.agriculture_outlined,
              size: size ?? 40,
              color: isDark ? Colors.grey[700] : Colors.grey[300],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(
                  isDark ? Colors.grey[700]! : Colors.grey[400]!,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
