import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'admin_layout.dart';
import '../../../application/providers/admin_dashboard_provider.dart';
import '../../../application/providers/app_providers.dart';
import '../../../domain/entities/crop.dart';
import '../../../core/constants/responsive.dart';
import '../../../core/utils/csv_export.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../widgets/admin_empty_state.dart';
import '../../widgets/admin_status_badge.dart';
import '../../widgets/admin_search_field.dart';
import '../widgets/pagination_controls.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'listing_detail_modal.dart';
import '../crops/edit_crop_screen.dart';

class AdminListingsScreen extends ConsumerStatefulWidget {
  const AdminListingsScreen({super.key});

  @override
  ConsumerState<AdminListingsScreen> createState() => _AdminListingsScreenState();
}

class _AdminListingsScreenState extends ConsumerState<AdminListingsScreen> {
  // Filters
  String _statusFilter = 'all';
  String _sortBy = 'date_desc';
  final _searchController = TextEditingController();
  Timer? _debounce;
  String _searchQuery = '';
  bool _isSearching = false; // Track search loading state
  
  // Pagination
  int _currentPage = 1;
  static const int _itemsPerPage = 50;
  
  // Bulk selection
  final Set<String> _selectedIds = {};
  bool _selectAll = false;
  
  // Advanced filters
  String? _categoryFilter;
  String? _countyFilter;
  double? _minPrice;
  double? _maxPrice;
  DateTime? _createdAfter;
  DateTime? _createdBefore;
  bool _showAdvancedFilters = false;

  int get _offset => (_currentPage - 1) * _itemsPerPage;
  bool get _hasSelection => _selectedIds.isNotEmpty;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _goToPreviousPage() {
    if (_currentPage > 1) {
      setState(() {
        _currentPage--;
        _selectedIds.clear();
        _selectAll = false;
      });
      ref.invalidate(adminListingsProvider);
    }
  }

  void _goToNextPage(int totalItems) {
    final totalPages = (totalItems / _itemsPerPage).ceil();
    if (_currentPage < totalPages) {
      setState(() {
        _currentPage++;
        _selectedIds.clear();
        _selectAll = false;
      });
      ref.invalidate(adminListingsProvider);
    }
  }
  
  void _clearFilters() {
    setState(() {
      _statusFilter = 'all';
      _searchController.clear();
      _searchQuery = '';
      _categoryFilter = null;
      _countyFilter = null;
      _minPrice = null;
      _maxPrice = null;
      _createdAfter = null;
      _createdBefore = null;
      _currentPage = 1;
      _selectedIds.clear();
      _selectAll = false;
    });
    ref.invalidate(adminListingsProvider);
  }

  void _toggleSelectAll(List<Crop> listings) {
    setState(() {
      if (_selectAll) {
        _selectedIds.clear();
        _selectAll = false;
      } else {
        _selectedIds.addAll(listings.map((c) => c.id));
        _selectAll = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return AdminLayout(
      currentRoute: '/admin/listings',
      child: SingleChildScrollView(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = ResponsiveHelper.constrainWidth(constraints.maxWidth);
            final padding = ResponsiveHelper.getPadding(width);
            
            return Center(
              child: Container(
                constraints: const BoxConstraints(
                  maxWidth: ResponsiveBreakpoints.maxContentWidth,
                ),
                padding: EdgeInsets.all(padding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Listings Management',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Stats Cards - Using flexible maxCrossAxisExtent
                    LayoutBuilder(
                      builder: (context, constraints) {
        final spacing = ResponsiveHelper.getCardSpacing(constraints.maxWidth);
        final isMobile = ResponsiveHelper.isMobile(constraints.maxWidth);
        
        final totalCountAsync = ref.watch(adminListingsCountProvider());                        return totalCountAsync.when(
                          data: (totalCount) {
                            // Calculate stats from total count and listings data
                            final listingsAsync = ref.watch(adminListingsProvider(offset: 0, limit: 1000));
                            
                            return listingsAsync.when(
                              data: (allListings) {
                                final available = allListings.where((c) => c.status.value == 'available').length;
                                final sold = allListings.where((c) => c.status.value == 'sold').length;
                                final expired = allListings.where((c) => c.status.value == 'expired').length;
                                
                                return GridView(
                                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                                    maxCrossAxisExtent: isMobile ? 150 : 200,
                                    crossAxisSpacing: spacing,
                                    mainAxisSpacing: spacing,
                                    childAspectRatio: 1.0,
                                  ),
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  children: [
                                    _StatsCard(
                                      title: 'Total Listings',
                                      value: totalCount.toString(),
                                      icon: Icons.inventory_2,
                                      color: theme.colorScheme.primary,
                                    ),
                                    _StatsCard(
                                      title: 'Available',
                                      value: available.toString(),
                                      icon: Icons.check_circle,
                                      color: const Color(0xFF10B981),
                                    ),
                                    _StatsCard(
                                      title: 'Sold',
                                      value: sold.toString(),
                                      icon: Icons.shopping_bag,
                                      color: const Color(0xFF3B82F6),
                                    ),
                                    _StatsCard(
                                      title: 'Expired',
                                      value: expired.toString(),
                                      icon: Icons.schedule,
                                      color: const Color(0xFFF59E0B),
                                    ),
                                  ],
                                );
                              },
                              loading: () => GridView(
                                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: isMobile ? 150 : 200,
                                  crossAxisSpacing: spacing,
                                  mainAxisSpacing: spacing,
                                  childAspectRatio: 1.0,
                                ),
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                children: [
                                  _StatsCard(
                                    title: 'Total', value: '...', icon: Icons.inventory_2,
                                    color: theme.colorScheme.primary,
                                  ),
                                  _StatsCard(
                                    title: 'Available', value: '...', icon: Icons.check_circle,
                                    color: const Color(0xFF10B981),
                                  ),
                                  _StatsCard(
                                    title: 'Sold', value: '...', icon: Icons.shopping_bag,
                                    color: const Color(0xFF3B82F6),
                                  ),
                                  _StatsCard(
                                    title: 'Expired', value: '...', icon: Icons.schedule,
                                    color: const Color(0xFFF59E0B),
                                  ),
                                ],
                              ),
                              error: (_, __) => GridView(
                                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: isMobile ? 150 : 200,
                                  crossAxisSpacing: spacing,
                                  mainAxisSpacing: spacing,
                                  childAspectRatio: 1.0,
                                ),
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                children: [
                                  _StatsCard(
                                    title: 'Total', value: '0', icon: Icons.inventory_2,
                                    color: theme.colorScheme.primary,
                                  ),
                                  _StatsCard(
                                    title: 'Available', value: '0', icon: Icons.check_circle,
                                    color: const Color(0xFF10B981),
                                  ),
                                  _StatsCard(
                                    title: 'Sold', value: '0', icon: Icons.shopping_bag,
                                    color: const Color(0xFF3B82F6),
                                  ),
                                  _StatsCard(
                                    title: 'Expired', value: '0', icon: Icons.schedule,
                                    color: const Color(0xFFF59E0B),
                                  ),
                                ],
                              ),
                            );
                          },
                          loading: () => const Center(child: CircularProgressIndicator()),
                          error: (_, __) => const Center(child: Text('Error loading stats')),
                        );
                      },
                    ),
                    const SizedBox(height: 24),

                    // Filters
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isMobile = ResponsiveHelper.isMobile(constraints.maxWidth);
                        
                        if (isMobile) {
                          return Column(
                            children: [
                              AdminSearchField(
                                controller: _searchController,
                                hintText: 'Search listings...',
                                onChanged: (value) {
                                  if (_debounce?.isActive ?? false) _debounce!.cancel();
                                  _debounce = Timer(const Duration(milliseconds: 300), () {
                                    setState(() {});
                                  });
                                },
                              ),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<String>(
                                value: _statusFilter,
                                decoration: InputDecoration(
                                  labelText: 'Status',
                                  filled: true,
                                  fillColor: theme.colorScheme.surfaceContainerHighest,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(
                                      ResponsiveBreakpoints.borderRadiusMedium,
                                    ),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                                items: const [
                                  DropdownMenuItem(value: 'all', child: Text('All')),
                                  DropdownMenuItem(value: 'available', child: Text('Available')),
                                  DropdownMenuItem(value: 'sold', child: Text('Sold')),
                                  DropdownMenuItem(value: 'expired', child: Text('Expired')),
                                ],
                                onChanged: (value) {
                                  setState(() {
                                    _statusFilter = value ?? 'all';
                                  });
                                },
                              ),
                            ],
                          );
                        }
                        
                        return Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: AdminSearchField(
                                controller: _searchController,
                                hintText: 'Search listings...',
                                isLoading: _isSearching,
                                onChanged: (value) {
                                  // Show loading immediately
                                  setState(() => _isSearching = true);
                                  
                                  // Cancel previous debounce timer
                                  if (_debounce?.isActive ?? false) _debounce!.cancel();
                                  
                                  // Debounce search to avoid excessive API calls
                                  _debounce = Timer(const Duration(milliseconds: 500), () {
                                    setState(() {
                                      _searchQuery = value;
                                      _currentPage = 1;
                                      _isSearching = false; // Hide loading when search executes
                                    });
                                    ref.invalidate(adminListingsProvider);
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _statusFilter,
                                decoration: InputDecoration(
                                  labelText: 'Status',
                                  filled: true,
                                  fillColor: theme.colorScheme.surfaceContainerHighest,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(
                                      ResponsiveBreakpoints.borderRadiusMedium,
                                    ),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                                items: const [
                                  DropdownMenuItem(value: 'all', child: Text('All')),
                                  DropdownMenuItem(value: 'available', child: Text('Available')),
                                  DropdownMenuItem(value: 'sold', child: Text('Sold')),
                                  DropdownMenuItem(value: 'expired', child: Text('Expired')),
                                ],
                                onChanged: (value) {
                                  setState(() {
                                    _statusFilter = value ?? 'all';
                                  });
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _sortBy,
                                decoration: InputDecoration(
                                  labelText: 'Sort By',
                                  filled: true,
                                  fillColor: theme.colorScheme.surfaceContainerHighest,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(
                                      ResponsiveBreakpoints.borderRadiusMedium,
                                    ),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                                items: const [
                                  DropdownMenuItem(value: 'date_desc', child: Text('Newest First')),
                                  DropdownMenuItem(value: 'date_asc', child: Text('Oldest First')),
                                  DropdownMenuItem(value: 'price_high', child: Text('Price: High to Low')),
                                  DropdownMenuItem(value: 'price_low', child: Text('Price: Low to High')),
                                  DropdownMenuItem(value: 'views_high', child: Text('Most Viewed')),
                                  DropdownMenuItem(value: 'views_low', child: Text('Least Viewed')),
                                  DropdownMenuItem(value: 'name_asc', child: Text('Name: A-Z')),
                                ],
                                onChanged: (value) {
                                  setState(() {
                                    _sortBy = value ?? 'date_desc';
                                  });
                                },
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 16),

                    // Action Buttons Row
                    Row(
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: () => setState(() => _showAdvancedFilters = !_showAdvancedFilters),
                          icon: Icon(_showAdvancedFilters ? Icons.expand_less : Icons.expand_more, size: 20),
                          label: Text(_showAdvancedFilters ? 'Hide Filters' : 'Show More Filters'),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          ),
                        ),
                        const Spacer(),
                        Consumer(
                          builder: (context, ref, _) {
                            final listingsAsync = ref.watch(adminListingsProvider(
                              offset: _offset,
                              limit: _itemsPerPage,
                            ));
                            final isEmpty = listingsAsync.when(
                              data: (listings) => listings.isEmpty,
                              loading: () => true,
                              error: (_, __) => true,
                            );
                            return FilledButton.icon(
                              onPressed: isEmpty ? null : _exportAll,
                              icon: const Icon(Icons.download),
                              label: const Text('Export All'),
                            );
                          },
                        ),
                      ],
                    ),

                    // Advanced Filters Panel
                    if (_showAdvancedFilters) ...[
                      const SizedBox(height: 12),
                      _buildAdvancedFilters(theme, width),
                    ],
                    
                    const SizedBox(height: 16),

                    // Bulk Operations Toolbar
                    if (_hasSelection) _buildBulkOperationsToolbar(theme),

                    const SizedBox(height: 16),

                    // Listings Grid
                    _buildListingsGrid(ref),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildPaginationControls(int totalCount, bool isMobile) {
    return PaginationControls(
      currentPage: _currentPage,
      totalItems: totalCount,
      itemsPerPage: _itemsPerPage,
      isMobile: isMobile,
      onPrevious: _goToPreviousPage,
      onNext: () => _goToNextPage(totalCount),
    );
  }

  Widget _buildListingsGrid(WidgetRef ref) {
    final listingsAsync = ref.watch(adminListingsProvider(
      offset: _offset,
      limit: _itemsPerPage,
      status: _statusFilter == 'all' ? null : _statusFilter,
      searchQuery: _searchQuery.isEmpty ? null : _searchQuery,
      category: _categoryFilter,
      county: _countyFilter,
      minPrice: _minPrice,
      maxPrice: _maxPrice,
      createdAfter: _createdAfter,
      createdBefore: _createdBefore,
      sortBy: _sortBy,
    ));
    
    final totalCountAsync = ref.watch(adminListingsCountProvider(
      status: _statusFilter == 'all' ? null : _statusFilter,
      searchQuery: _searchQuery.isEmpty ? null : _searchQuery,
      category: _categoryFilter,
      county: _countyFilter,
      minPrice: _minPrice,
      maxPrice: _maxPrice,
      createdAfter: _createdAfter,
      createdBefore: _createdBefore,
    ));

    return listingsAsync.when(
      data: (listings) {
        // Server already filtered and sorted - no need for client-side processing
        if (listings.isEmpty) {
          return AdminEmptyState(
            icon: Icons.inventory_2_outlined,
            title: 'No listings found',
            subtitle: 'Listings will appear here once farmers add them',
          );
        }

        final totalCount = totalCountAsync.valueOrNull ?? 0;

        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final isMobile = ResponsiveHelper.isMobile(width);
            final spacing = ResponsiveHelper.getCardSpacing(width);
            
            return Column(
              children: [
                // Select All Row
                Row(
                  children: [
                    Checkbox(
                      value: _selectAll,
                      onChanged: (_) => _toggleSelectAll(listings),
                    ),
                    Text('Select All on Page (${listings.length} items)'),
                    const Spacer(),
                    Text('Total: $totalCount', style: Theme.of(context).textTheme.bodyMedium),
                  ],
                ),
                const SizedBox(height: 12),
                
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: isMobile ? 300 : ResponsiveBreakpoints.gridMaxCrossAxisExtent,
                    crossAxisSpacing: spacing,
                    mainAxisSpacing: spacing,
                    childAspectRatio: isMobile ? 0.70 : 0.68, // Taller cards to fit all content
                  ),
                  itemCount: listings.length,
                  itemBuilder: (context, index) {
                    final crop = listings[index];
                    final isSelected = _selectedIds.contains(crop.id);
                    
                    return _ListingCard(
                      title: crop.cropName,
                      price: CurrencyFormatter.formatWithUnit(crop.price, crop.unit.displayName),
                      farmer: crop.farmerName ?? 'Unknown',
                      status: crop.status.value,
                      imageUrl: crop.imageUrls?.isNotEmpty == true ? crop.imageUrls!.first : null,
                      location: crop.locationCounty,
                      quantity: '${crop.quantityAvailable} ${crop.unit.value}',
                      viewCount: crop.viewCount,
                      isFeatured: false, // TODO: Check user_actions table for featured status
                      description: crop.description,
                      farmerPhone: crop.farmerPhone,
                      expiresAt: crop.expiresAt,
                      isSelected: isSelected,
                      onTap: () => _showListingDetail(crop),
                      onFeature: () => _featureListing(crop.id, crop.cropName),
                      onRemove: () => _removeListing(crop.id, crop.cropName),
                      onSelectionChanged: (selected) {
                        setState(() {
                          if (selected) {
                            _selectedIds.add(crop.id);
                          } else {
                            _selectedIds.remove(crop.id);
                            _selectAll = false;
                          }
                        });
                      },
                    );
                  },
                ),
                const SizedBox(height: 24),
                _buildPaginationControls(totalCount, isMobile),
              ],
            );
          },
        );
  },
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(48),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (error, stack) => AdminEmptyState(
        icon: Icons.error_outline,
        title: 'Error loading listings',
        subtitle: error.toString(),
      ),
    );
  }

  void _showListingDetail(Crop crop) async {
    // Clear any existing error snackbars
    ScaffoldMessenger.of(context).clearSnackBars();
    
    final result = await showDialog(
      context: context,
      builder: (context) => ListingDetailModal(
        crop: crop,
        onEdit: () async {
          Navigator.of(context).pop(); // Close the modal
          final edited = await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => EditCropScreen(crop: crop, isAdminMode: true),
            ),
          );
          // Refresh if edited
          if (edited == true) {
            ref.invalidate(adminListingsProvider);
            ref.invalidate(adminListingsCountProvider);
            
            // Show success feedback
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Row(
                    children: [
                      const Icon(Icons.check_circle, color: Colors.white),
                      const SizedBox(width: 12),
                      Text('"${crop.cropName}" updated successfully'),
                    ],
                  ),
                  backgroundColor: Colors.green,
                ),
              );
            }
          }
        },
        onFeature: () {
          Navigator.of(context).pop();
          _featureListing(crop.id, crop.cropName);
        },
        onRemove: () {
          Navigator.of(context).pop();
          _removeListing(crop.id, crop.cropName);
        },
      ),
    );
  }

  Future<void> _featureListing(String listingId, String title) async {
    // Dismiss any existing errors
    ScaffoldMessenger.of(context).clearSnackBars();
    
    try {
      final currentUser = await ref.read(currentUserProvider.future);
      final adminRepo = ref.read(adminRepositoryProvider);
      await adminRepo.featureListing(
        listingId: listingId,
        adminId: currentUser!.id,
      );
      // Refresh data from server
      ref.invalidate(adminListingsProvider);
      ref.invalidate(adminListingsCountProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 12),
                Text('"$title" featured successfully'),
              ],
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text('Error: ${e.toString()}')),
              ],
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'DISMISS',
              textColor: Colors.white,
              onPressed: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
              },
            ),
          ),
        );
      }
    }
  }

  Future<void> _removeListing(String listingId, String title) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (context) {
        String selectedReason = 'Violates Policy';
        return AlertDialog(
          title: const Text('Remove Listing'),
          content: StatefulBuilder(
            builder: (context, setState) => DropdownButtonFormField<String>(
              value: selectedReason,
              decoration: const InputDecoration(labelText: 'Reason'),
              items: const [
                DropdownMenuItem(value: 'Violates Policy', child: Text('Violates Policy')),
                DropdownMenuItem(value: 'Spam', child: Text('Spam')),
                DropdownMenuItem(value: 'Expired', child: Text('Expired')),
                DropdownMenuItem(value: 'User Request', child: Text('User Request')),
              ],
              onChanged: (v) => setState(() => selectedReason = v!),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(
              onPressed: () => Navigator.pop(context, selectedReason),
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Remove'),
            ),
          ],
        );
      },
    );

    if (reason != null && mounted) {
      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Deleting listing...'),
                ],
              ),
            ),
          ),
        ),
      );
      
      try {
        final currentUser = await ref.read(currentUserProvider.future);
        
        // Use provider method to ensure all caches are invalidated
        await ref.read(adminListingsProvider(offset: _offset, limit: _itemsPerPage).notifier).removeListing(
          listingId: listingId,
          adminId: currentUser!.id,
          reason: reason,
        );
        
        // Close loading dialog
        if (mounted) Navigator.pop(context);
        
        // Refresh count provider separately
        ref.invalidate(adminListingsCountProvider);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(child: Text('\"$title\" deleted successfully')),
                ],
              ),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        // Close loading dialog
        if (mounted) Navigator.pop(context);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.error, color: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(child: Text('Error: ${e.toString()}')),
                ],
              ),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 5),
            ),
          );
        }
      }
    }
  }

  Widget _buildAdvancedFilters(ThemeData theme, double width) {
    final isMobile = ResponsiveHelper.isMobile(width);
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(ResponsiveBreakpoints.borderRadiusMedium),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Advanced Filters', style: theme.textTheme.titleSmall),
          const SizedBox(height: 12),
          
          // Price Range
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    labelText: 'Min Price',
                    prefixText: 'KSh ',
                    filled: true,
                    fillColor: theme.colorScheme.surface,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (v) => setState(() => _minPrice = double.tryParse(v)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    labelText: 'Max Price',
                    prefixText: 'KSh ',
                    filled: true,
                    fillColor: theme.colorScheme.surface,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (v) => setState(() => _maxPrice = double.tryParse(v)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          
          // Category and County
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _categoryFilter,
                  decoration: InputDecoration(
                    labelText: 'Category',
                    filled: true,
                    fillColor: theme.colorScheme.surface,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('All Categories')),
                    DropdownMenuItem(value: 'cereals', child: Text('Cereals')),
                    DropdownMenuItem(value: 'vegetables', child: Text('Vegetables')),
                    DropdownMenuItem(value: 'fruits', child: Text('Fruits')),
                    DropdownMenuItem(value: 'legumes', child: Text('Legumes')),
                    DropdownMenuItem(value: 'tubers', child: Text('Tubers')),
                    DropdownMenuItem(value: 'other', child: Text('Other')),
                  ],
                  onChanged: (v) => setState(() => _categoryFilter = v),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    labelText: 'County',
                    filled: true,
                    fillColor: theme.colorScheme.surface,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onChanged: (v) => setState(() => _countyFilter = v.isEmpty ? null : v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          
          // Action Buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: _clearFilters,
                child: const Text('Clear All'),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () {
                  setState(() => _currentPage = 1);
                  ref.invalidate(adminListingsProvider);
                },
                child: const Text('Apply Filters'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBulkOperationsToolbar(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(ResponsiveBreakpoints.borderRadiusMedium),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle, color: theme.colorScheme.onPrimaryContainer),
          const SizedBox(width: 12),
          Text(
            '${_selectedIds.length} selected',
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
          const Spacer(),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              TextButton.icon(
                onPressed: () => setState(() {
                  _selectedIds.clear();
                  _selectAll = false;
                }),
                icon: const Icon(Icons.close, size: 18),
                label: const Text('Clear'),
              ),
              FilledButton.icon(
                onPressed: _bulkRemove,
                icon: const Icon(Icons.delete, size: 18),
                label: const Text('Remove'),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
              ),
              FilledButton.icon(
                onPressed: _bulkFeature,
                icon: const Icon(Icons.star, size: 18),
                label: const Text('Feature'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFF59E0B),
                  foregroundColor: Colors.white,
                ),
              ),
              FilledButton.icon(
                onPressed: _bulkChangeStatus,
                icon: const Icon(Icons.swap_horiz, size: 18),
                label: const Text('Status'),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
              ),
              FilledButton.icon(
                onPressed: _exportSelected,
                icon: const Icon(Icons.download, size: 18),
                label: const Text('Export'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _bulkRemove() async {
    if (_selectedIds.isEmpty) return;
    
    final reason = await showDialog<String>(
      context: context,
      builder: (context) {
        String selectedReason = 'Violates Policy';
        return AlertDialog(
          title: Text('Remove ${_selectedIds.length} Listings'),
          content: StatefulBuilder(
            builder: (context, setState) => DropdownButtonFormField<String>(
              value: selectedReason,
              decoration: const InputDecoration(labelText: 'Reason'),
              items: const [
                DropdownMenuItem(value: 'Violates Policy', child: Text('Violates Policy')),
                DropdownMenuItem(value: 'Spam', child: Text('Spam')),
                DropdownMenuItem(value: 'Expired', child: Text('Expired')),
                DropdownMenuItem(value: 'User Request', child: Text('User Request')),
              ],
              onChanged: (v) => setState(() => selectedReason = v!),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(
              onPressed: () => Navigator.pop(context, selectedReason),
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Remove All'),
            ),
          ],
        );
      },
    );

    if (reason != null && mounted) {
      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Removing listings...'),
                ],
              ),
            ),
          ),
        ),
      );
      
      try {
        final currentUser = await ref.read(currentUserProvider.future);
        final deleteCount = _selectedIds.length; // Store count BEFORE clearing
        
        // Perform deletion
        await ref.read(adminListingsProvider(offset: _offset, limit: _itemsPerPage).notifier).bulkRemoveListings(
          listingIds: _selectedIds.toList(),
          adminId: currentUser!.id,
          reason: reason,
        );
        
        // Close loading dialog
        if (mounted) Navigator.pop(context);
        
        setState(() {
          _selectedIds.clear();
          _selectAll = false;
        });
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white),
                  const SizedBox(width: 12),
                  Text('$deleteCount listing(s) deleted successfully'),
                ],
              ),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        // Close loading dialog
        if (mounted) Navigator.pop(context);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.error, color: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(child: Text('Error: ${e.toString()}')),
                ],
              ),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 5),
            ),
          );
        }
      }
    }
  }

  Future<void> _bulkFeature() async {
    if (_selectedIds.isEmpty) return;
    
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Feature ${_selectedIds.length} Listings'),
        content: const Text('Are you sure you want to feature all selected listings?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Feature All'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      // Dismiss any existing errors
      ScaffoldMessenger.of(context).clearSnackBars();
      
      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Featuring listings...'),
                ],
              ),
            ),
          ),
        ),
      );
      
      try {
        final currentUser = await ref.read(currentUserProvider.future);
        await ref.read(adminListingsProvider(offset: _offset, limit: _itemsPerPage).notifier).bulkFeatureListings(
          listingIds: _selectedIds.toList(),
          adminId: currentUser!.id,
        );
        
        // Close loading dialog
        if (mounted) Navigator.pop(context);
        
        setState(() {
          _selectedIds.clear();
          _selectAll = false;
        });
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white),
                  SizedBox(width: 12),
                  Text('Listings featured successfully'),
                ],
              ),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        // Close loading dialog
        if (mounted) Navigator.pop(context);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.error, color: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(child: Text('Error: ${e.toString()}')),
                ],
              ),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 5),
              action: SnackBarAction(
                label: 'DISMISS',
                textColor: Colors.white,
                onPressed: () {
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                },
              ),
            ),
          );
        }
      }
    }
  }

  Future<void> _bulkChangeStatus() async {
    if (_selectedIds.isEmpty) return;
    
    final status = await showDialog<String>(
      context: context,
      builder: (context) {
        String selectedStatus = 'available';
        return AlertDialog(
          title: Text('Change Status (${_selectedIds.length} listings)'),
          content: StatefulBuilder(
            builder: (context, setState) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Select new status for all selected listings:'),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selectedStatus,
                  decoration: const InputDecoration(
                    labelText: 'New Status',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'available', child: Text('Available')),
                    DropdownMenuItem(value: 'sold', child: Text('Sold')),
                    DropdownMenuItem(value: 'expired', child: Text('Expired')),
                  ],
                  onChanged: (v) => setState(() => selectedStatus = v!),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(
              onPressed: () => Navigator.pop(context, selectedStatus),
              child: const Text('Update All'),
            ),
          ],
        );
      },
    );

    if (status != null && mounted) {
      // Dismiss any existing errors
      ScaffoldMessenger.of(context).clearSnackBars();
      
      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Updating status...'),
                ],
              ),
            ),
          ),
        ),
      );
      
      try {
        final currentUser = await ref.read(currentUserProvider.future);
        final updateCount = _selectedIds.length;
        
        await ref.read(adminListingsProvider(offset: _offset, limit: _itemsPerPage).notifier).bulkChangeStatus(
          listingIds: _selectedIds.toList(),
          status: status,
          adminId: currentUser!.id,
        );
        
        // Close loading dialog
        if (mounted) Navigator.pop(context);
        
        setState(() {
          _selectedIds.clear();
          _selectAll = false;
        });
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white),
                  const SizedBox(width: 12),
                  Text('$updateCount listing(s) status updated to "$status"'),
                ],
              ),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        // Close loading dialog
        if (mounted) Navigator.pop(context);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.error, color: Colors.white),
                  const SizedBox(width: 12),
                  Expanded(child: Text('Error: ${e.toString()}')),
                ],
              ),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 5),
              action: SnackBarAction(
                label: 'DISMISS',
                textColor: Colors.white,
                onPressed: () {
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                },
              ),
            ),
          );
        }
      }
    }
  }

  Future<void> _exportSelected() async {
    if (_selectedIds.isEmpty) return;
    
    try {
      final listings = ref.read(adminListingsProvider(offset: _offset, limit: _itemsPerPage));
      await listings.when(
        data: (crops) {
          final selectedCrops = crops.where((c) => _selectedIds.contains(c.id)).toList();
          CsvExport.exportListings(
            listings: selectedCrops,
            filename: 'AgriConnect_Selected_Listings_${DateTime.now().millisecondsSinceEpoch}.csv',
          );
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Export started'), backgroundColor: Colors.green),
            );
          }
        },
        loading: () {},
        error: (_, __) {},
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export error: ${e.toString()}'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _exportAll() async {
    try {
      // Fetch all listings (no pagination limit)
      final listings = ref.read(adminListingsProvider(
        offset: 0,
        limit: 10000, // Large limit to get all
        status: _statusFilter == 'all' ? null : _statusFilter,
        searchQuery: _searchQuery.isEmpty ? null : _searchQuery,
        category: _categoryFilter,
        county: _countyFilter,
        minPrice: _minPrice,
        maxPrice: _maxPrice,
        createdAfter: _createdAfter,
        createdBefore: _createdBefore,
        sortBy: _sortBy,
      ));
      
      await listings.when(
        data: (crops) {
          CsvExport.exportListings(
            listings: crops,
            filename: 'AgriConnect_All_Listings_${DateTime.now().millisecondsSinceEpoch}.csv',
          );
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Export started'), backgroundColor: Colors.green),
            );
          }
        },
        loading: () {},
        error: (e, _) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Export error: $e'), backgroundColor: Colors.red),
            );
          }
        },
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export error: ${e.toString()}'), backgroundColor: Colors.red),
        );
      }
    }
  }
}

class _StatsCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatsCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      padding: const EdgeInsets.all(ResponsiveBreakpoints.paddingMobile),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(
          ResponsiveBreakpoints.borderRadiusMedium,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withOpacity(0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              color: color,
              size: 20,
            ),
          ),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontSize: 12,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const Spacer(),
        ],
      ),
    );
  }
}

class _ListingCard extends StatelessWidget {
  final String title;
  final String price;
  final String farmer;
  final String status;
  final String? imageUrl;
  final String? location;
  final String? quantity;
  final int viewCount;
  final bool isFeatured;
  final String? description;
  final String? farmerPhone;
  final DateTime? expiresAt;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onFeature;
  final VoidCallback onRemove;
  final Function(bool) onSelectionChanged;

  const _ListingCard({
    required this.title,
    required this.price,
    required this.farmer,
    required this.status,
    this.imageUrl,
    this.location,
    this.quantity,
    required this.viewCount,
    this.isFeatured = false,
    this.description,
    this.farmerPhone,
    this.expiresAt,
    this.isSelected = false,
    required this.onTap,
    required this.onFeature,
    required this.onRemove,
    required this.onSelectionChanged,
  });

  // Quality scoring logic
  Map<String, dynamic> _getQualityInfo() {
    final hasImage = imageUrl != null;
    final hasDescription = description != null && description!.length > 20;
    final hasPhone = farmerPhone != null;
    final isExpired = expiresAt != null && expiresAt!.isBefore(DateTime.now());
    
    if (!hasImage || isExpired) {
      return {
        'label': isExpired ? 'Expired' : 'Missing Image',
        'color': Colors.red,
        'icon': Icons.error,
      };
    } else if (!hasPhone || !hasDescription) {
      final missing = <String>[];
      if (!hasPhone) missing.add('phone');
      if (!hasDescription) missing.add('description');
      return {
        'label': 'Incomplete',
        'tooltip': 'Missing: ${missing.join(", ")}',
        'color': const Color(0xFFF59E0B),
        'icon': Icons.warning,
      };
    } else {
      return {
        'label': 'Complete',
        'color': Colors.green,
        'icon': Icons.check_circle,
      };
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(ResponsiveBreakpoints.borderRadiusMedium),
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(
            ResponsiveBreakpoints.borderRadiusMedium,
          ),
          border: isSelected
              ? Border.all(color: theme.colorScheme.primary, width: 2)
              : null,
          boxShadow: [
            BoxShadow(
              color: theme.shadowColor.withOpacity(0.08),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image with fixed height and featured badge
            Stack(
              children: [
              SizedBox(
                height: 140,
                width: double.infinity,
                child: Container(
                  color: theme.colorScheme.surfaceContainerHighest,
                  child: imageUrl != null
                      ? CachedNetworkImage(
                          imageUrl: imageUrl!,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Center(
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          errorWidget: (context, url, error) => Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.broken_image,
                                  size: 40,
                                  color: theme.colorScheme.error,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Image Error',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: theme.colorScheme.error,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.image_not_supported,
                                size: 48,
                                color: theme.colorScheme.outline,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'No Image',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: theme.colorScheme.outline,
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
              ),
              // Selection Checkbox
              Positioned(
                top: 8,
                left: 8,
                child: Checkbox(
                  value: isSelected,
                  onChanged: (v) => onSelectionChanged(v ?? false),
                  fillColor: WidgetStateProperty.resolveWith<Color>((states) {
                    if (states.contains(WidgetState.selected)) {
                      return theme.colorScheme.primary;
                    }
                    return Colors.white;
                  }),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Quality badge with tooltip
                    Builder(
                      builder: (context) {
                        final quality = _getQualityInfo();
                        final badge = Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: (quality['color'] as Color).withOpacity(0.9),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(quality['icon'] as IconData, size: 12, color: Colors.white),
                              const SizedBox(width: 4),
                              Text(
                                quality['label'] as String,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        );
                        
                        // Add tooltip if available
                        if (quality.containsKey('tooltip')) {
                          return Tooltip(
                            message: quality['tooltip'] as String,
                            child: badge,
                          );
                        }
                        return badge;
                      },
                    ),
                    // Featured badge
                    if (isFeatured)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B).withOpacity(0.9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.star, size: 12, color: Colors.white),
                            const SizedBox(width: 4),
                            Text('Featured', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              // View count badge
              Positioned(
                bottom: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.remove_red_eye, size: 12, color: Colors.white),
                      const SizedBox(width: 4),
                      Text(
                        viewCount.toString(),
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          // Content area with proper constraints
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Title
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                // Price
                Text(
                  price,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFF10B981),
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                // Farmer
                Row(
                  children: [
                    Icon(Icons.person, size: 11, color: theme.colorScheme.onSurfaceVariant),
                    const SizedBox(width: 3),
                    Flexible(
                      child: Text(
                        farmer,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: 11,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                // Location
                if (location != null) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(Icons.location_on, size: 11, color: theme.colorScheme.onSurfaceVariant),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(
                          location!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontSize: 11,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
                // Quantity
                if (quantity != null) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(Icons.inventory_2, size: 11, color: theme.colorScheme.onSurfaceVariant),
                      const SizedBox(width: 3),
                      Text(
                        quantity!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: 11,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                // Actions row
                Row(
                  children: [
                    _buildStatusBadge(status, theme),
                    const Spacer(),
                    // Feature button (smaller for card)
                    InkWell(
                      onTap: onFeature,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        child: Icon(
                          isFeatured ? Icons.star : Icons.star_border,
                          size: 18,
                          color: const Color(0xFFF59E0B),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    // Remove button (smaller for card)
                    InkWell(
                      onTap: onRemove,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        child: Icon(
                          Icons.delete_outline,
                          size: 18,
                          color: const Color(0xFFEF4444),
                        ),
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
    );
  }

  Widget _buildStatusBadge(String status, ThemeData theme) {
    switch (status) {
      case 'available':
        return AdminStatusBadge.active('Available');
      case 'sold':
        return AdminStatusBadge.info('Sold');
      case 'expired':
        return AdminStatusBadge.warning('Expired');
      default:
        return AdminStatusBadge(
          label: status,
          backgroundColor: theme.colorScheme.surfaceContainerHighest,
          textColor: theme.colorScheme.onSurface,
        );
    }
  }
}


