import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../application/providers/app_providers.dart';
import '../../../application/providers/admin_reports_provider.dart';
import '../../../application/notifiers/crop_notifier.dart';
import '../../../application/notifiers/message_notifier.dart';
import '../../../core/utils/location_helper.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../domain/entities/user.dart';
import '../../../domain/entities/crop.dart';

class CropDetailScreen extends ConsumerStatefulWidget {
  final String cropId;

  const CropDetailScreen({super.key, required this.cropId});

  @override
  ConsumerState<CropDetailScreen> createState() => _CropDetailScreenState();
}

class _CropDetailScreenState extends ConsumerState<CropDetailScreen> {
  int _currentImageIndex = 0;
  final PageController _pageController = PageController();
  bool _viewCountIncremented = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _incrementViewCount() {
    if (!_viewCountIncremented) {
      _viewCountIncremented = true;
      // Add delay to prevent rapid refresh counting (user must view for 2 seconds)
      Future.delayed(const Duration(seconds: 2), () {
        ref.read(cropNotifierProvider).incrementViewCount(widget.cropId);
      });
    }
  }

  Future<void> _startConversation(
    BuildContext context,
    WidgetRef ref,
    User user,
    Crop crop,
  ) async {
    try {
      // Start or get conversation with farmer
      final conversation = await ref
          .read(messageNotifierProvider)
          .startConversation(
            buyerId: user.id,
            farmerId: crop.farmerId,
            cropId: crop.id,
          );

      if (context.mounted) {
        context.push('/chat/${conversation.id}');
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _sendQuickMessage(
    BuildContext context,
    WidgetRef ref,
    User user,
    Crop crop,
    String message,
  ) async {
    try {
      // Show loading indicator
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              ),
              SizedBox(width: 12),
              Text('Sending message...'),
            ],
          ),
          duration: Duration(seconds: 2),
        ),
      );

      // Start or get conversation
      final conversation = await ref
          .read(messageNotifierProvider)
          .startConversation(
            buyerId: user.id,
            farmerId: crop.farmerId,
            cropId: crop.id,
          );

      // Send the quick message
      await ref.read(messageNotifierProvider).sendMessage(
            conversationId: conversation.id,
            senderId: user.id,
            messageText: message,
          );

      if (context.mounted) {
        // Clear loading snackbar
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        
        // Show success feedback
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 12),
                Text('Message sent!'),
              ],
            ),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );

        // Navigate to chat
        context.push('/chat/${conversation.id}');
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showReportDialog(BuildContext context, Crop crop) async {
    String? selectedReason;
    final reasons = [
      ('Misleading information', Icons.warning_amber),
      ('Scam or fraud', Icons.error_outline),
      ('Already sold', Icons.check_circle_outline),
      ('Duplicate listing', Icons.content_copy),
      ('Inappropriate content', Icons.block),
      ('Other', Icons.more_horiz),
    ];

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.flag, color: Colors.red.shade700),
              const SizedBox(width: 12),
              const Text('Report Listing'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Help us keep AgriConnect safe and trustworthy.',
                  style: TextStyle(fontSize: 13, color: Colors.grey),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Why are you reporting this listing?',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                ...reasons.map((reasonData) => RadioListTile<String>(
                      title: Row(
                        children: [
                          Icon(reasonData.$2, size: 18, color: Colors.grey),
                          const SizedBox(width: 8),
                          Text(reasonData.$1, 
                            style: const TextStyle(fontSize: 14)),
                        ],
                      ),
                      value: reasonData.$1,
                      groupValue: selectedReason,
                      onChanged: (value) {
                        setState(() {
                          selectedReason = value;
                        });
                      },
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                    )),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, 
                        size: 16, color: Colors.blue.shade700),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Reports are reviewed within 24 hours',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: selectedReason == null
                  ? null
                  : () async {
                      Navigator.pop(dialogContext);
                      // Submit report to database
                      try {
                        final reportsRepo = ref.read(reportsRepositoryProvider);
                        final currentUser = ref.read(currentUserProvider).value;
                        if (currentUser != null) {
                          await reportsRepo.create(
                            cropId: crop.id,
                            reporterId: currentUser.id,
                            reason: selectedReason!,
                          );
                        }
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Row(
                                children: [
                                  const Icon(Icons.check_circle, color: Colors.white),
                                  const SizedBox(width: 12),
                                  const Expanded(
                                    child: Text('Report submitted successfully! Our team will review it shortly.'),
                                  ),
                                ],
                              ),
                              backgroundColor: Colors.green.shade700,
                              duration: const Duration(seconds: 4),
                            ),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error submitting report: $e'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red.shade700,
              ),
              child: const Text('Submit Report'),
            ),
          ],
        ),
      ),
    );
  }

  void _showShareDialog(BuildContext context, Crop crop) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.share, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            const Text('Share Listing'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(
              Icons.upcoming,
              size: 64,
              color: Theme.of(context).colorScheme.primary.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'Coming Soon',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Share functionality is currently being configured and will be available in a future update.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cropAsync = ref.watch(cropProvider(widget.cropId));
    final userAsync = ref.watch(currentUserProvider);
    final user = userAsync.value;

    // Increment view count when crop loads
    cropAsync.whenData((_) => _incrementViewCount());

    return Scaffold(
      body: cropAsync.when(
        data: (cropData) {
          final crop = cropData as Crop;
          final images = crop.imageUrls ?? [];

          return CustomScrollView(
            slivers: [
              // Image carousel in app bar
              SliverAppBar(
                expandedHeight: 300,
                pinned: true,
                actions: [
                  if (user != null && user.id != crop.farmerId)
                    PopupMenuButton<String>(
                      icon: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.9),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.more_vert, color: Colors.black87),
                      ),
                      tooltip: 'More options',
                      onSelected: (value) {
                        if (value == 'report') {
                          _showReportDialog(context, crop);
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'report',
                          child: Row(
                            children: [
                              Icon(Icons.flag, size: 20, color: Colors.red),
                              SizedBox(width: 12),
                              Text('Report Listing', style: TextStyle(fontWeight: FontWeight.w500)),
                            ],
                          ),
                        ),
                      ],
                    ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: images.isNotEmpty
                      ? Stack(
                          children: [
                            GestureDetector(
                              onTap: () => _openImageViewer(images, _currentImageIndex),
                              child: SizedBox(
                                height: 300,
                                child: PageView.builder(
                                  controller: _pageController,
                                  onPageChanged: (index) {
                                    setState(() {
                                      _currentImageIndex = index;
                                    });
                                  },
                                  itemCount: images.length,
                                  itemBuilder: (context, index) {
                                    // Use Hero animation for first image only
                                    if (index == 0) {
                                      return Hero(
                                        tag: 'crop-${crop.id}',
                                        child: CachedNetworkImage(
                                          imageUrl: images[index],
                                          fit: BoxFit.cover,
                                          placeholder: (context, url) =>
                                              const Center(
                                                  child: CircularProgressIndicator()),
                                          errorWidget: (context, url, error) =>
                                              const Icon(Icons.error),
                                        ),
                                      );
                                    }
                                    return CachedNetworkImage(
                                      imageUrl: images[index],
                                      fit: BoxFit.cover,
                                      placeholder: (context, url) =>
                                          const Center(
                                              child: CircularProgressIndicator()),
                                      errorWidget: (context, url, error) =>
                                          const Icon(Icons.error),
                                    );
                                  },
                                ),
                              ),
                            ),
                            // Image indicator
                            if (images.length > 1)
                              Positioned(
                                bottom: 16,
                                left: 0,
                                right: 0,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: List.generate(
                                    images.length,
                                    (index) => Container(
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                      ),
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: _currentImageIndex == index
                                            ? Colors.white
                                            : Colors.white.withOpacity(0.5),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        )
                      : Container(
                          color: Colors.grey[200],
                          child: const Icon(
                            Icons.agriculture,
                            size: 100,
                          ),
                        ),
                ),
              ),

              // Crop details
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title and price
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  crop.cropName,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  CurrencyFormatter.formatPrice(crop.price, showDecimals: true),
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall
                                      ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                ),
                                Text(
                                  'per ${crop.unit.displayName}',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          // Share button
                          IconButton.filledTonal(
                            icon: const Icon(Icons.share),
                            onPressed: () => _showShareDialog(context, crop),
                            tooltip: 'Share listing',
                          ),
                          // Save button
                          FutureBuilder<bool>(
                            future: user != null
                                ? ref
                                    .read(cropRepositoryProvider)
                                    .isCropSaved(user.id, crop.id)
                                : Future.value(false),
                            builder: (context, snapshot) {
                              final isSaved = snapshot.data ?? false;
                              return IconButton.filledTonal(
                                icon: Icon(
                                  isSaved
                                      ? Icons.bookmark
                                      : Icons.bookmark_border,
                                ),
                                onPressed: user == null
                                    ? null
                                    : () async {
                                        try {
                                          await ref
                                              .read(cropNotifierProvider)
                                              .toggleSave(
                                                user.id,
                                                crop.id,
                                              );
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(isSaved
                                                    ? 'Removed from saved'
                                                    : 'Added to saved'),
                                              ),
                                            );
                                          }
                                        } catch (e) {
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text('Error: $e'),
                                                backgroundColor: Colors.red,
                                              ),
                                            );
                                          }
                                        }
                                      },
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Details cards
                      _DetailCard(
                        icon: Icons.inventory,
                        title: 'Available',
                        value:
                            '${crop.quantityAvailable} ${crop.unit.displayName}',
                      ),
                      const SizedBox(height: 12),

                      _DetailCard(
                        icon: Icons.category,
                        title: 'Category',
                        value: crop.category.displayName,
                      ),
                      const SizedBox(height: 12),

                      Consumer(
                        builder: (context, ref, _) {
                          final currentUser = ref.watch(currentUserProvider).value;
                          final userCounty = currentUser?.locationCounty;
                          
                          String locationText = LocationHelper.formatLocation(
                            crop.locationCounty,
                            subcounty: crop.locationSubcounty,
                          );
                          
                          String? proximityLabel;
                          if (userCounty != null && userCounty.isNotEmpty) {
                            proximityLabel = LocationHelper.getDistanceLabel(
                              userCounty,
                              crop.locationCounty,
                              cropSubcounty: crop.locationSubcounty,
                            );
                          }
                          
                          if (proximityLabel != null) {
                            locationText += '\n$proximityLabel';
                          }
                          
                          return _DetailCard(
                            icon: Icons.location_on,
                            title: 'Location',
                            value: locationText,
                          );
                        },
                      ),
                      const SizedBox(height: 12),

                      _DetailCard(
                        icon: Icons.calendar_today,
                        title: 'Listed',
                        value: DateFormat('MMM dd, yyyy').format(crop.createdAt),
                      ),
                      const SizedBox(height: 12),

                      _DetailCard(
                        icon: Icons.visibility,
                        title: 'Views',
                        value: '${crop.viewCount} ${crop.viewCount == 1 ? "view" : "views"}',
                      ),
                      const SizedBox(height: 24),

                      // Description
                      if (crop.description != null &&
                          crop.description!.isNotEmpty) ...[
                        Text(
                          'Description',
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          crop.description!,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 24),
                      ],

                      // Farmer info
                      Text(
                        'Seller Information',
                        style:
                            Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                      const SizedBox(height: 12),

                      Card(
                        child: InkWell(
                          onTap: () {
                            // Navigate to seller's public profile
                            context.push('/profile/${crop.farmerId}');
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 30,
                                  backgroundColor:
                                      Theme.of(context).colorScheme.primary,
                                  backgroundImage: crop.farmerAvatarUrl != null
                                      ? CachedNetworkImageProvider(crop.farmerAvatarUrl!)
                                      : null,
                                  child: crop.farmerAvatarUrl == null
                                      ? Text(
                                          crop.farmerName?.substring(0, 1).toUpperCase() ??
                                              'F',
                                          style: const TextStyle(
                                            fontSize: 24,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        )
                                      : null,
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              crop.farmerName ?? 'Farmer',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                            ),
                                          ),
                                          Icon(
                                            Icons.chevron_right,
                                            color: Colors.grey[400],
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.access_time,
                                            size: 14,
                                            color: Colors.grey[600],
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            'Member since ${_formatMemberSince(crop.createdAt)}',
                                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      // Response time indicator
                                      FutureBuilder(
                                        future: ref.read(authRepositoryProvider).getUserResponseTime(crop.farmerId),
                                        builder: (context, snapshot) {
                                          if (snapshot.hasData && snapshot.data != null && snapshot.data!.hasData) {
                                            final responseTime = snapshot.data!;
                                            return Row(
                                              children: [
                                                Icon(
                                                  Icons.speed,
                                                  size: 14,
                                                  color: Colors.green[700],
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  'Usually responds ${responseTime.responseLabel}',
                                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                    color: Colors.green[700],
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                              ],
                                            );
                                          }
                                          return const SizedBox.shrink();
                                        },
                                      ),
                                      const SizedBox(height: 8),
                                      if (crop.farmerPhone != null)
                                        InkWell(
                                          onTap: () {
                                            final phone = crop.farmerPhone!.replaceAll('+', '').replaceAll(' ', '');
                                            final message = Uri.encodeComponent(
                                              'Hi! I\'m interested in your ${crop.cropName} listing on AgriConnect. Is it still available?'
                                            );
                                            final whatsappUrl = 'https://wa.me/$phone?text=$message';
                                            // Open WhatsApp - will launch browser/app
                                            launchUrl(Uri.parse(whatsappUrl));
                                          },
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.phone,
                                                size: 16,
                                                color: Colors.green,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                crop.farmerPhone!,
                                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                                  color: Colors.green,
                                                  decoration: TextDecoration.underline,
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              Icon(
                                                Icons.open_in_new,
                                                size: 14,
                                                color: Colors.green,
                                              ),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 100), // Space for bottom button
                    ],
                  ),
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 60, color: Colors.red),
              const SizedBox(height: 16),
              Text('Error loading crop: $error'),
            ],
          ),
        ),
      ),
      // Contact button
      bottomNavigationBar: cropAsync.maybeWhen(
        data: (cropData) {
          final crop = cropData as Crop;
          
          // Don't show contact button if viewing own crop
          if (user?.id == crop.farmerId) {
            return const SizedBox.shrink();
          }
          
          // Determine button state
          final bool isOwnListing = user?.id == crop.farmerId;
          final bool isSold = crop.status == ListingStatus.sold;
          final bool isExpired = crop.status == ListingStatus.expired;
          final bool isAvailable = crop.status == ListingStatus.available;
          
          String buttonText = 'Contact Seller';
          bool isEnabled = user != null && !isOwnListing && isAvailable;
          
          if (isOwnListing) {
            buttonText = 'Your Listing';
          } else if (isSold) {
            buttonText = 'Sold Out';
          } else if (isExpired) {
            buttonText = 'Listing Expired';
          } else if (user == null) {
            buttonText = 'Login to Contact';
          }

          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: isEnabled
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Quick inquiry buttons
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _QuickMessageChip(
                              label: 'Is this available?',
                              icon: Icons.check_circle_outline,
                              onTap: () => _sendQuickMessage(
                                context, ref, user!, crop,
                                'Hi! Is this ${crop.cropName} still available?',
                              ),
                            ),
                            const SizedBox(width: 8),
                            _QuickMessageChip(
                              label: 'What\'s your best price?',
                              icon: Icons.payments_outlined,
                              onTap: () => _sendQuickMessage(
                                context, ref, user!, crop,
                                'Hi! What\'s your best price for ${crop.cropName}?',
                              ),
                            ),
                            const SizedBox(width: 8),
                            _QuickMessageChip(
                              label: 'When can I pick up?',
                              icon: Icons.schedule,
                              onTap: () => _sendQuickMessage(
                                context, ref, user!, crop,
                                'Hi! When can I pick up the ${crop.cropName}?',
                              ),
                            ),
                            const SizedBox(width: 8),
                            _QuickMessageChip(
                              label: 'More photos?',
                              icon: Icons.photo_camera_outlined,
                              onTap: () => _sendQuickMessage(
                                context, ref, user!, crop,
                                'Hi! Can I see more photos of the ${crop.cropName}?',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Main contact button
                      FilledButton.icon(
                        onPressed: () => _startConversation(context, ref, user!, crop),
                        icon: const Icon(Icons.message),
                        label: Text(buttonText),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(double.infinity, 48),
                        ),
                      ),
                    ],
                  )
                : FilledButton.icon(
                    onPressed: null,
                    icon: Icon(
                      isOwnListing
                          ? Icons.person
                          : isSold || isExpired
                              ? Icons.block
                              : Icons.message,
                    ),
                    label: Text(buttonText),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                    ),
                  ),
          );
        },
        orElse: () => const SizedBox.shrink(),
      ),
    );
  }

  void _openImageViewer(List<String> images, int initialIndex) {
    final cropAsync = ref.read(cropProvider(widget.cropId));
    final crop = cropAsync.value;
    
    Navigator.push(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black.withOpacity(0.5),
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            title: crop != null
                ? Text(
                    crop.cropName,
                    style: const TextStyle(color: Colors.white),
                  )
                : null,
          ),
          body: Stack(
            children: [
              Center(
                child: PageView.builder(
                  controller: PageController(initialPage: initialIndex),
                  itemCount: images.length,
                  onPageChanged: (index) {
                    setState(() {
                      _currentImageIndex = index;
                    });
                  },
                  itemBuilder: (context, index) {
                    return InteractiveViewer(
                      minScale: 0.5,
                      maxScale: 4.0,
                      child: Center(
                        child: CachedNetworkImage(
                          imageUrl: images[index],
                          fit: BoxFit.contain,
                          placeholder: (context, url) =>
                              const Center(child: CircularProgressIndicator(color: Colors.white)),
                          errorWidget: (context, url, error) =>
                              const Icon(Icons.error, color: Colors.white, size: 48),
                        ),
                      ),
                    );
                  },
                ),
              ),
              // Image counter and crop info overlay
              Positioned(
                bottom: 32,
                left: 16,
                right: 16,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (images.length > 1)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${_currentImageIndex + 1} / ${images.length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    if (crop != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.7),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.agriculture,
                              color: Colors.white.withOpacity(0.9),
                              size: 16,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                '${crop.cropName} • ${CurrencyFormatter.formatWithUnit(crop.price, crop.unit.displayName)}',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.9),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatMemberSince(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    
    if (difference.inDays < 30) {
      return 'this month';
    } else if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      return '$months ${months == 1 ? "month" : "months"} ago';
    } else {
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${months[date.month - 1]} ${date.year}';
    }
  }
}

class _QuickMessageChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _QuickMessageChip({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(icon, size: 16),
      label: Text(label, style: const TextStyle(fontSize: 12)),
      onPressed: onTap,
      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      labelStyle: TextStyle(
        color: Theme.of(context).colorScheme.onPrimaryContainer,
      ),
      side: BorderSide.none,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    );
  }
}

class _DetailCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _DetailCard({
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.grey[600],
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
