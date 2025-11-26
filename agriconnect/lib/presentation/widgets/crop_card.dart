import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:timeago/timeago.dart' as timeago;
import '../../domain/entities/crop.dart';
import '../../application/notifiers/crop_notifier.dart';
import '../../application/providers/app_providers.dart';
import '../../core/utils/location_helper.dart';
import '../../core/utils/currency_formatter.dart';
import 'image_placeholder.dart';

/// Crop card widget for grid display
class CropCard extends ConsumerWidget {
  final Crop crop;

  const CropCard({
    super.key,
    required this.crop,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(currentUserProvider).value;
    final isSavedAsync = ref.watch(isCropSavedProvider(crop.id));
    final imageCount = (crop.imageUrls?.length ?? 0);

    return Semantics(
      label: '${crop.cropName}, ${CurrencyFormatter.formatWithUnit(crop.price, crop.unit.displayName)}, ${LocationHelper.formatLocation(crop.locationCounty, subcounty: crop.locationSubcounty)}',
      button: true,
      enabled: true,
      child: InkWell(
        onTap: () => context.push('/crop/${crop.id}'),
        child: Card(
        clipBehavior: Clip.antiAlias,
        elevation: 2,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Crop Image with Save Button Overlay and Image Count
            AspectRatio(
              aspectRatio: 1,
              child: Stack(
              children: [
                Positioned.fill(
                  child: crop.primaryImageUrl.isNotEmpty
                      ? Hero(
                          tag: 'crop-${crop.id}',
                          child: CachedNetworkImage(
                            imageUrl: crop.primaryImageUrl,
                            fit: BoxFit.cover,
                            fadeInDuration: const Duration(milliseconds: 300),
                            placeholder: (context, url) => ImageLoadingPlaceholder(),
                            errorWidget: (context, url, error) => ImagePlaceholder(isError: true),
                          ),
                        )
                      : ImagePlaceholder(),
                ),
                // Image count badge - enhanced visibility
                if (imageCount > 1)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.75),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.photo_camera,
                            size: 14,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$imageCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                // Next image indicator
                if (imageCount > 1)
                  Positioned(
                    top: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 30,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            Colors.transparent,
                            Colors.black.withOpacity(0.2),
                          ],
                        ),
                      ),
                      child: const Icon(
                        Icons.arrow_forward_ios,
                        size: 12,
                        color: Colors.white70,
                      ),
                    ),
                  ),
                // Save/Unsave Button
                if (currentUser != null && currentUser.id != crop.farmerId)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: isSavedAsync.when(
                      data: (isSaved) => Material(
                        color: Colors.white,
                        shape: const CircleBorder(),
                        elevation: 2,
                        child: Semantics(
                          label: isSaved ? 'Remove ${crop.cropName} from saved crops' : 'Save ${crop.cropName} to your favorites',
                          button: true,
                          child: IconButton(
                            icon: Icon(
                              isSaved ? Icons.favorite : Icons.favorite_border,
                              color: isSaved ? Colors.red : Colors.grey[600],
                            ),
                            tooltip: isSaved ? 'Remove from saved' : 'Save crop',
                            onPressed: () async {
                            HapticFeedback.lightImpact();
                            final cropNotifier = ref.read(cropNotifierProvider);
                            await cropNotifier.toggleSave(currentUser.id, crop.id);
                            
                            // Force refresh of all saved crops providers
                            ref.invalidate(isCropSavedProvider(crop.id));
                            ref.invalidate(savedCropsProvider);
                            
                            // Show feedback
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(isSaved ? 'Removed from saved' : 'Added to saved'),
                                  duration: const Duration(seconds: 1),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          },
                        ),
                      ),
                        ),
                      loading: () => const Padding(
                        padding: EdgeInsets.all(12.0),
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                      error: (_, __) => const Icon(Icons.favorite_border),
                    ),
                  ),
                // Status Badge
                if (crop.status != ListingStatus.available)
                  Positioned(
                    bottom: 8,
                    left: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: crop.status == ListingStatus.sold
                            ? Colors.red.withOpacity(0.9)
                            : Colors.orange.withOpacity(0.9),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        crop.status == ListingStatus.sold ? 'SOLD' : 'EXPIRED',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                // Expiry warning badge (only if not sold/expired)
                if (crop.status == ListingStatus.available)
                  () {
                    final daysUntilExpiry =
                        crop.expiresAt?.difference(DateTime.now()).inDays ?? 0;
                    if (daysUntilExpiry <= 3 && daysUntilExpiry > 0) {
                      return Positioned(
                        bottom: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.orange.withOpacity(0.9),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.access_time,
                                size: 10,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '$daysUntilExpiry day${daysUntilExpiry == 1 ? '' : 's'}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  }(),
              ],
              ),
            ),
            // Crop Info - Compact padding to prevent overflow
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Crop Name
                  Text(
                    crop.cropName,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  // Price with negotiable badge
                  Row(
                    children: [
                      Text(
                        CurrencyFormatter.formatWithUnit(crop.price, crop.unit.displayName),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (crop.isNegotiable) const SizedBox(width: 6),
                      if (crop.isNegotiable)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green[50],
                            borderRadius: BorderRadius.circular(3),
                            border: Border.all(color: Colors.green, width: 0.5),
                          ),
                          child: Text(
                            'NEGOTIABLE',
                            style: TextStyle(
                              fontSize: 8,
                              color: Colors.green[700],
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  // Location with proximity
                  Consumer(
                    builder: (context, ref, _) {
                      final currentUser = ref.watch(currentUserProvider).value;
                      final userCounty = currentUser?.locationCounty;
                      
                      String? proximityLabel;
                      if (userCounty != null && userCounty.isNotEmpty) {
                        proximityLabel = LocationHelper.getDistanceLabel(
                          userCounty,
                          crop.locationCounty,
                          cropSubcounty: crop.locationSubcounty,
                        );
                      }
                      
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.location_on,
                                size: 12,
                                color: Colors.grey[600],
                              ),
                              const SizedBox(width: 2),
                              Expanded(
                                child: Text(
                                  LocationHelper.formatLocation(
                                    crop.locationCounty,
                                    subcounty: crop.locationSubcounty,
                                  ),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey[600],
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          if (proximityLabel != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              proximityLabel,
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.green[700],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 1),
                  // Freshness indicator
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.access_time,
                        size: 10,
                        color: Colors.grey[500],
                      ),
                      const SizedBox(width: 2),
                      Text(
                        'Listed ${timeago.format(crop.createdAt, locale: 'en_short')}',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.grey[500],
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }
}
