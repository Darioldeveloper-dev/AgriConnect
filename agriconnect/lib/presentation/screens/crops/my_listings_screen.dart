import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../application/providers/app_providers.dart';
import '../../../application/notifiers/crop_notifier.dart';
import '../../../domain/entities/crop.dart';
import '../../../core/utils/currency_formatter.dart';

class MyListingsScreen extends ConsumerStatefulWidget {
  const MyListingsScreen({super.key});

  @override
  ConsumerState<MyListingsScreen> createState() => _MyListingsScreenState();
}

class _MyListingsScreenState extends ConsumerState<MyListingsScreen>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late TabController _tabController;
  bool _selectionMode = false;
  final Set<String> _selectedCropIds = {};

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }
  
  void _toggleSelectionMode() {
    HapticFeedback.selectionClick();
    setState(() {
      _selectionMode = !_selectionMode;
      if (!_selectionMode) {
        _selectedCropIds.clear();
      }
    });
  }
  
  void _toggleCropSelection(String cropId) {
    setState(() {
      if (_selectedCropIds.contains(cropId)) {
        _selectedCropIds.remove(cropId);
      } else {
        _selectedCropIds.add(cropId);
      }
    });
  }
  
  Future<void> _bulkMarkAsSold() async {
    if (_selectedCropIds.isEmpty) return;
    
    HapticFeedback.mediumImpact();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mark as Sold'),
        content: Text('Mark ${_selectedCropIds.length} listing${_selectedCropIds.length == 1 ? '' : 's'} as sold?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Mark as Sold'),
          ),
        ],
      ),
    );
    
    if (confirm == true && mounted) {
      try {
        for (final cropId in _selectedCropIds) {
          await ref.read(cropNotifierProvider).markAsSold(cropId);
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('${_selectedCropIds.length} listing${_selectedCropIds.length == 1 ? '' : 's'} marked as sold')),
          );
          _toggleSelectionMode();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: ${e.toString()}'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }
  
  Future<void> _bulkDelete() async {
    if (_selectedCropIds.isEmpty) return;
    
    HapticFeedback.mediumImpact();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Listings'),
        content: Text('Permanently delete ${_selectedCropIds.length} listing${_selectedCropIds.length == 1 ? '' : 's'}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    
    if (confirm == true && mounted) {
      try {
        for (final cropId in _selectedCropIds) {
          // Delete crop - image cleanup handled by notifier
          await ref.read(cropNotifierProvider).deleteCrop(cropId, null);
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white),
                  const SizedBox(width: 12),
                  Text('${_selectedCropIds.length} listing${_selectedCropIds.length == 1 ? '' : 's'} deleted successfully'),
                ],
              ),
              backgroundColor: Colors.green,
            ),
          );
          _toggleSelectionMode();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: ${e.toString()}'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Required for AutomaticKeepAliveClientMixin
    // UPGRADED: Using StreamProvider for real-time updates
    final mycropsAsync = ref.watch(mycropsStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: _selectionMode
            ? Text('${_selectedCropIds.length} selected')
            : const Text('My Listings'),
        leading: _selectionMode
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: _toggleSelectionMode,
              )
            : null,
        actions: _selectionMode
            ? [
                if (_selectedCropIds.isNotEmpty) ...[
                  IconButton(
                    icon: const Icon(Icons.check_circle),
                    onPressed: _bulkMarkAsSold,
                    tooltip: 'Mark as Sold',
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: _bulkDelete,
                    tooltip: 'Delete',
                  ),
                ],
              ]
            : [
                IconButton(
                  icon: const Icon(Icons.checklist),
                  onPressed: _toggleSelectionMode,
                  tooltip: 'Select Multiple',
                ),
                IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () => context.push('/add-crop'),
                  tooltip: 'Add New Listing',
                ),
              ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: TabBar(
            controller: _tabController,
            tabs: const [
              Tab(text: 'Active'),
              Tab(text: 'Sold'),
              Tab(text: 'Expired'),
            ],
          ),
        ),
      ),
      body: mycropsAsync.when(
        data: (crops) {
          if (crops.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    size: 100,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'No Listings Yet',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Create your first crop listing',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 32),
                  FilledButton.icon(
                    onPressed: () => context.push('/add-crop'),
                    icon: const Icon(Icons.add),
                    label: const Text('Add Listing'),
                  ),
                ],
              ),
            );
          }

          // Calculate stats
          final activeCrops =
              crops.where((c) => c.status == ListingStatus.available).length;
          final soldCrops =
              crops.where((c) => c.status == ListingStatus.sold).length;
          final expiredCrops =
              crops.where((c) => c.status == ListingStatus.expired).length;
          final totalViews = crops.fold<int>(0, (sum, c) => sum + c.viewCount);

          // Filter crops by tab
          final activeCropsList = crops
              .where((c) => c.status == ListingStatus.available)
              .toList();
          final soldCropsList =
              crops.where((c) => c.status == ListingStatus.sold).toList();
          final expiredCropsList =
              crops.where((c) => c.status == ListingStatus.expired).toList();

          // Check for expiring soon crops (expires within 3 days)
          final expiringCrops = activeCropsList.where((crop) {
            final daysUntilExpiry = crop.expiresAt.difference(DateTime.now()).inDays;
            return daysUntilExpiry >= 0 && daysUntilExpiry <= 3;
          }).toList();

          return Column(
            children: [
              // Expiring Soon Warning Banner
              if (expiringCrops.isNotEmpty)
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    border: Border.all(color: Colors.orange.shade300),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        color: Colors.orange.shade700,
                        size: 32,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '⏰ Expiring Soon',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: Colors.orange.shade900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              expiringCrops.length == 1
                                  ? '1 listing expires in ${expiringCrops.first.expiresAt.difference(DateTime.now()).inDays} days'
                                  : '${expiringCrops.length} listings expiring within 3 days',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.orange.shade800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_ios,
                        size: 16,
                        color: Colors.orange.shade700,
                      ),
                    ],
                  ),
                ),

              // Stats Card
              _StatsCard(
                activeCount: activeCrops,
                soldCount: soldCrops,
                expiredCount: expiredCrops,
                totalViews: totalViews,
              ),

              // Tab Content
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _CropsList(
                      crops: activeCropsList,
                      emptyMessage: 'No active listings',
                      selectionMode: _selectionMode,
                      selectedIds: _selectedCropIds,
                      onToggleSelection: _toggleCropSelection,
                    ),
                    _CropsList(
                      crops: soldCropsList,
                      emptyMessage: 'No sold listings',
                      selectionMode: _selectionMode,
                      selectedIds: _selectedCropIds,
                      onToggleSelection: _toggleCropSelection,
                    ),
                    _CropsList(
                      crops: expiredCropsList,
                      emptyMessage: 'No expired listings',
                      selectionMode: _selectionMode,
                      selectedIds: _selectedCropIds,
                      onToggleSelection: _toggleCropSelection,
                    ),
                  ],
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
              Text('Error: $error'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  ref.invalidate(mycropsProvider);
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/add-crop'),
        child: const Icon(Icons.add),
      ),
    );
  }
}

// Stats Card Widget
class _StatsCard extends StatelessWidget {
  final int activeCount;
  final int soldCount;
  final int expiredCount;
  final int totalViews;

  const _StatsCard({
    required this.activeCount,
    required this.soldCount,
    required this.expiredCount,
    required this.totalViews,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: _StatItem(
                label: 'Active',
                value: activeCount.toString(),
                color: Colors.green,
                icon: Icons.check_circle,
              ),
            ),
            Expanded(
              child: _StatItem(
                label: 'Views',
                value: totalViews.toString(),
                color: Colors.blue,
                icon: Icons.visibility,
              ),
            ),
            Expanded(
              child: _StatItem(
                label: 'Sold',
                value: soldCount.toString(),
                color: Colors.orange,
                icon: Icons.shopping_bag,
              ),
            ),
            if (expiredCount > 0)
              Expanded(
                child: _StatItem(
                  label: 'Expired',
                  value: expiredCount.toString(),
                  color: Colors.red,
                  icon: Icons.schedule,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;

  const _StatItem({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 8),
        Text(
          value,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

// Crops List Widget
class _CropsList extends ConsumerWidget {
  final List<Crop> crops;
  final String emptyMessage;
  final bool selectionMode;
  final Set<String> selectedIds;
  final Function(String) onToggleSelection;

  const _CropsList({
    required this.crops,
    required this.emptyMessage,
    required this.selectionMode,
    required this.selectedIds,
    required this.onToggleSelection,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (crops.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox_outlined, size: 80, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              emptyMessage,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.grey[700],
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Pull down to refresh',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                  ),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () {
                ref.invalidate(mycropsProvider);
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(mycropsProvider);
      },
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: crops.length,
        itemBuilder: (context, index) {
          final crop = crops[index];
          final isSelected = selectedIds.contains(crop.id);
          return _CropListingCard(
            crop: crop,
            selectionMode: selectionMode,
            isSelected: isSelected,
            onToggleSelection: () => onToggleSelection(crop.id),
          );
        },
      ),
    );
  }
}

// Crop Listing Card
class _CropListingCard extends ConsumerWidget {
  final Crop crop;
  final bool selectionMode;
  final bool isSelected;
  final VoidCallback onToggleSelection;

  const _CropListingCard({
    required this.crop,
    required this.selectionMode,
    required this.isSelected,
    required this.onToggleSelection,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusColor = _getStatusColor(crop.status);
    final statusIcon = _getStatusIcon(crop.status);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      color: isSelected ? Colors.blue.shade50 : null,
      elevation: isSelected ? 4 : 1,
      child: Column(
        children: [
          // Image and basic info
          InkWell(
            onTap: selectionMode 
                ? onToggleSelection 
                : () => context.push('/crop/${crop.id}'),
            child: Row(
              children: [
                // Selection checkbox (in selection mode)
                if (selectionMode)
                  Checkbox(
                    value: isSelected,
                    onChanged: (_) => onToggleSelection(),
                  ),
                // Crop image
                ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    bottomLeft: Radius.circular(12),
                  ),
                  child: crop.primaryImageUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: crop.primaryImageUrl,
                          width: 100,
                          height: 100,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            color: Colors.grey[200],
                            child: const Center(
                              child: CircularProgressIndicator(),
                            ),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: Colors.grey[200],
                            child: const Icon(Icons.agriculture, size: 40),
                          ),
                        )
                      : Container(
                          width: 100,
                          height: 100,
                          color: Colors.grey[200],
                          child: const Icon(Icons.agriculture, size: 40),
                        ),
                ),

                // Crop details
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                crop.cropName,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: statusColor.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(statusIcon, size: 14, color: statusColor),
                                  const SizedBox(width: 4),
                                  Text(
                                    crop.status.value.toUpperCase(),
                                    style: TextStyle(
                                      color: statusColor,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          CurrencyFormatter.formatWithUnit(crop.price, crop.unit.displayName, showDecimals: true),
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${crop.quantityAvailable} ${crop.unit.displayName} • ${crop.viewCount} ${crop.viewCount == 1 ? "view" : "views"}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        Text(
                          crop.locationCounty,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        Text(
                          'Listed ${DateFormat('MMM dd, yyyy').format(crop.createdAt)}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Colors.grey[600],
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // Action buttons
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                if (crop.status == ListingStatus.available) ...[
                  TextButton.icon(
                    onPressed: () => _quickMarkAsSold(context, ref),
                    icon: const Icon(Icons.check_circle_outline, size: 18),
                    label: const Text('Mark Sold'),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      context.push('/edit-crop', extra: crop);
                    },
                    icon: const Icon(Icons.edit, size: 18),
                    label: const Text('Edit'),
                  ),
                ],
                if (crop.status == ListingStatus.expired) ...[
                  TextButton.icon(
                    onPressed: () => _showRenewDialog(context, ref),
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('Renew'),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.green,
                    ),
                  ),
                ],
                TextButton.icon(
                  onPressed: () => _showDeleteDialog(context, ref),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Delete'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showRenewDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Renew Listing'),
        content: const Text(
          'Renew this listing for another 30 days?\n\n'
          'It will become active again and visible to buyers.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              try {
                await ref.read(cropNotifierProvider).renewListing(crop.id);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Listing renewed for 7 days!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: Colors.green,
            ),
            child: const Text('Renew'),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(ListingStatus status) {
    switch (status) {
      case ListingStatus.available:
        return Colors.green;
      case ListingStatus.sold:
        return Colors.blue;
      case ListingStatus.expired:
        return Colors.red;
    }
  }

  IconData _getStatusIcon(ListingStatus status) {
    switch (status) {
      case ListingStatus.available:
        return Icons.check_circle;
      case ListingStatus.sold:
        return Icons.shopping_bag;
      case ListingStatus.expired:
        return Icons.schedule;
    }
  }

  void _quickMarkAsSold(BuildContext context, WidgetRef ref) async {
    HapticFeedback.mediumImpact();
    // Quick action with undo option
    String? pendingCropId = crop.id;
    
    final snackBarController = ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white),
            SizedBox(width: 12),
            Text('Marking as sold...'),
          ],
        ),
        backgroundColor: Colors.orange,
        duration: const Duration(seconds: 3),
        action: SnackBarAction(
          label: 'UNDO',
          textColor: Colors.white,
          onPressed: () {
            pendingCropId = null; // Cancel the operation
          },
        ),
      ),
    );

    // Wait for undo window
    await Future.delayed(const Duration(seconds: 3));

    if (pendingCropId != null) {
      try {
        // Dismiss the "Marking as sold..." snackbar immediately before action
        snackBarController.close();
        
        await ref.read(cropNotifierProvider).markAsSold(crop.id);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('"${crop.cropName}" marked as sold! Check Sold tab 💰'),
                  ),
                ],
              ),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 2),
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } else {
      // User pressed UNDO - dismiss the snackbar
      snackBarController.close();
    }
  }

  void _showDeleteDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Listing?'),
        content: Text(
          'Are you sure you want to delete "${crop.cropName}"?\\n\\n'
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              try {
                await ref.read(cropNotifierProvider).deleteCrop(
                      crop.id,
                      crop.imageUrls,
                    );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Row(
                        children: [
                          const Icon(Icons.check_circle, color: Colors.white),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text('"${crop.cropName}" deleted successfully'),
                          ),
                        ],
                      ),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
