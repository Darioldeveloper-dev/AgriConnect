import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../application/providers/app_providers.dart';
import '../../../core/constants/crop_categories.dart';
import '../../../domain/entities/user.dart';
import '../../../domain/entities/crop.dart';
import '../../../domain/entities/crop_filters.dart';
import '../../widgets/crop_card.dart';
import '../../widgets/skeleton_loader.dart';
import '../../widgets/filter_sheet.dart';

/// Home screen - Browse available crops
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with AutomaticKeepAliveClientMixin {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  final _categoryScrollController = ScrollController();
  CropFilters _filters = const CropFilters();
  Timer? _searchDebounce;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    _categoryScrollController.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  void _loadMore() {
    final currentCrops = ref.read(cropsStreamProvider(_filters)).value;
    if (currentCrops != null && currentCrops.length >= _filters.limit) {
      setState(() {
        _filters = _filters.copyWith(page: _filters.page + 1);
      });
    }
  }

  void _onSearchChanged(String query) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      setState(() {
        _filters = _filters.copyWith(
          searchQuery: query.isEmpty ? null : query,
          page: 1,
        );
      });
    });
  }

  void _onCategorySelected(CropCategory? category) {
    setState(() {
      _filters = _filters.copyWith(
        category: category,
        page: 1,
      );
    });
    
    // Auto-scroll to show selected category chip
    if (category != null) {
      final index = CropCategories.all.indexOf(category);
      // Scroll to approximate position (100 pixels per chip)
      Future.delayed(const Duration(milliseconds: 100), () {
        if (_categoryScrollController.hasClients) {
          final position = (index + 1) * 100.0; // Offset for \"All\" chip
          _categoryScrollController.animateTo(
            position,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    } else {
      // Scroll back to start when "All" is selected
      Future.delayed(const Duration(milliseconds: 100), () {
        if (_categoryScrollController.hasClients) {
          _categoryScrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => FilterSheet(
        initialFilters: _filters,
        onApply: (filters) {
          setState(() {
            _filters = filters;
          });
        },
      ),
    );
  }

  Future<void> _onRefresh() async {
    setState(() {
      _filters = _filters.copyWith(page: 1);
    });
    // StreamProvider refreshes automatically, just reset pagination
    await Future.delayed(const Duration(milliseconds: 300));
  }

  Future<bool> _onWillPop() async {
    // FIX for Issue #5: Add confirmation dialog before exiting app
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Exit AgriConnect?'),
        content: const Text('Are you sure you want to exit the app?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Exit'),
          ),
        ],
      ),
    );
    return shouldExit ?? false;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Required for AutomaticKeepAliveClientMixin
    // UPGRADED: Using StreamProvider for real-time updates
    final cropsAsync = ref.watch(cropsStreamProvider(_filters));
    final categoryCountsAsync = ref.watch(categoryCountsStreamProvider);

    // FIX for Issue #5: Wrap with PopScope to handle back button
    return PopScope(
      canPop: false, // Prevent immediate exit
      onPopInvoked: (didPop) async {
        if (didPop) return;
        final shouldPop = await _onWillPop();
        if (shouldPop && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Text('AgriConnect'),
            const SizedBox(width: 8),
            // Admin role indicator badge
            Consumer(
              builder: (context, ref, _) {
                final userAsync = ref.watch(currentUserProvider);
                final user = userAsync.value;
                if (user?.isAdmin == true) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.purple.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.purple, width: 1),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.admin_panel_settings, size: 14, color: Colors.purple[700]),
                        const SizedBox(width: 4),
                        Text(
                          'ADMIN',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.purple[700],
                          ),
                        ),
                      ],
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ],
        ),
        actions: [
          // Notification bell with badge
          Consumer(
            builder: (context, ref, _) {
              final unreadCountAsync = ref.watch(unreadNotificationsCountStreamProvider);
              return unreadCountAsync.when(
                data: (count) => Stack(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.notifications_outlined),
                      onPressed: () => context.push('/notifications'),
                    ),
                    if (count > 0)
                      Positioned(
                        right: 8,
                        top: 8,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 18,
                            minHeight: 18,
                          ),
                          child: Text(
                            count > 99 ? '99+' : count.toString(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                  ],
                ),
                loading: () => IconButton(
                  icon: const Icon(Icons.notifications_outlined),
                  onPressed: () => context.push('/notifications'),
                ),
                error: (_, __) => IconButton(
                  icon: const Icon(Icons.notifications_outlined),
                  onPressed: () => context.push('/notifications'),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => context.push('/profile'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _onRefresh,
        child: cropsAsync.when(
          data: (crops) => _buildCropsList(crops, categoryCountsAsync),
          loading: () => _buildLoadingState(),
          error: (error, stack) => _buildErrorState(error.toString()),
        ),
      ),
    ), // End Scaffold
    ); // End PopScope - FIX for Issue #5
  }

  Widget _buildCropsList(List<Crop> crops, AsyncValue<Map<String, int>> categoryCountsAsync) {
    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: CustomScrollView(
        controller: _scrollController,
        slivers: [
        // Search Bar
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search by crop name, location, or farmer...',
                helperText: 'Find crops by name, county, or farmer\'s name',
                helperMaxLines: 1,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _onSearchChanged('');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ),

        // Filter Button and Category Chips
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                // Filter Button with active state indicator
                Badge(
                  isLabelVisible: _filters.activeFilterCount > 0,
                  label: Text('${_filters.activeFilterCount}'),
                  child: FilledButton.tonalIcon(
                    onPressed: _showFilterSheet,
                    icon: Icon(
                      _filters.activeFilterCount > 0
                          ? Icons.filter_alt
                          : Icons.filter_list,
                    ),
                    label: Text(_filters.activeFilterCount > 0
                        ? 'Filters (${_filters.activeFilterCount})'
                        : 'Filters'),
                    style: _filters.activeFilterCount > 0
                        ? FilledButton.styleFrom(
                            backgroundColor: Theme.of(context).colorScheme.primary,
                            foregroundColor: Theme.of(context).colorScheme.onPrimary,
                          )
                        : null,
                  ),
                ),
                const SizedBox(width: 8),
                // Sort Button
                PopupMenuButton<CropSortBy>(
                  icon: const Icon(Icons.sort),
                  tooltip: 'Sort by',
                  onSelected: (sortBy) {
                    setState(() {
                      _filters = _filters.copyWith(sortBy: sortBy, page: 1);
                    });
                  },
                  itemBuilder: (context) => CropSortBy.values.map((sortBy) {
                    return PopupMenuItem(
                      value: sortBy,
                      child: Row(
                        children: [
                          if (_filters.sortBy == sortBy)
                            const Icon(Icons.check, size: 18)
                          else
                            const SizedBox(width: 18),
                          const SizedBox(width: 12),
                          Text(sortBy.displayName),
                        ],
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(width: 8),
                // Category Chips (horizontal scroll)
                Expanded(
                  child: SingleChildScrollView(
                    controller: _categoryScrollController,
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.only(left: 4, right: 12),
                    child: Row(
                      children: [
                        // All chip - no count shown, mutually exclusive with categories
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Semantics(
                            label: 'Show all crop categories',
                            selected: _filters.category == null,
                            child: ChoiceChip(
                              label: const Text('All'),
                              selected: _filters.category == null,
                              onSelected: (selected) {
                                if (selected) _onCategorySelected(null);
                              },
                            ),
                          ),
                        ),
                        // Category chips
                        ...CropCategories.all.map((category) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: categoryCountsAsync.when(
                              data: (counts) {
                                final count = counts[category.value] ?? 0;
                                return Semantics(
                                  label: 'Filter by ${category.displayName}${count > 0 ? ", $count available" : ""}',
                                  selected: _filters.category == category,
                                  child: ChoiceChip(
                                    label: Text(
                                      count > 0
                                          ? '${CropCategories.getIcon(category)} ${category.displayName} ($count)'
                                          : '${CropCategories.getIcon(category)} ${category.displayName}',
                                    ),
                                    selected: _filters.category == category,
                                    onSelected: (selected) {
                                      _onCategorySelected(selected ? category : null);
                                    },
                                  ),
                                );
                              },
                              loading: () => ChoiceChip(
                                label: Text(
                                  '${CropCategories.getIcon(category)} ${category.displayName}',
                                ),
                                selected: _filters.category == category,
                                onSelected: (selected) {
                                  _onCategorySelected(selected ? category : null);
                                },
                              ),
                              error: (_, __) => ChoiceChip(
                                label: Text(
                                  '${CropCategories.getIcon(category)} ${category.displayName}',
                                ),
                                selected: _filters.category == category,
                                onSelected: (selected) {
                                  _onCategorySelected(selected ? category : null);
                                },
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 16)),

        // Crops Count with context
        if (crops.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                _filters.searchQuery != null || _filters.category != null || _filters.minPrice != null || _filters.maxPrice != null
                    ? '${crops.length} crop${crops.length != 1 ? 's' : ''} match${crops.length == 1 ? 'es' : ''} your filters'
                    : '${crops.length} crop${crops.length != 1 ? 's' : ''} available',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 14,
                ),
              ),
            ),
          ),

        const SliverToBoxAdapter(child: SizedBox(height: 8)),

        // Crops Grid
        if (crops.isEmpty)
          SliverFillRemaining(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Consumer(
                  builder: (context, ref, child) {
                    final userAsync = ref.watch(currentUserProvider);
                    final user = userAsync.value;
                    
                    // Determine message based on filters and user role
                    String title;
                    String subtitle;
                    IconData icon;
                    
                    if (_filters.searchQuery != null || _filters.category != null) {
                      // Filter/search active
                      title = 'No crops found';
                      subtitle = 'Try adjusting your search or filters';
                      icon = Icons.search_off;
                    } else {
                      // Empty state - role-based messaging
                      icon = Icons.agriculture;
                      if (user?.isFarmer == true) {
                        title = 'No Crops Available Yet';
                        subtitle = 'Be the first to list your crops and connect with buyers!';
                      } else if (user?.isAdmin == true) {
                        title = 'No Crops Listed Yet';
                        subtitle = 'Platform ready. Waiting for farmers to list their crops.';
                      } else {
                        // Buyer or not logged in
                        title = 'No Crops Available Yet';
                        subtitle = 'Check back soon for fresh listings from local farmers!';
                      }
                    }
                    
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          icon,
                          size: 80,
                          color: Colors.grey[300],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          title,
                          style: Theme.of(context).textTheme.headlineSmall,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          subtitle,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.grey[600],
                          ),
                          textAlign: TextAlign.center,
                        ),
                        // Show search query if present
                        if (_filters.searchQuery != null && _filters.searchQuery!.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            'No results for "${_filters.searchQuery}"',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.grey[500],
                              fontStyle: FontStyle.italic,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                        const SizedBox(height: 24),
                        // Clear search button when searching
                        if (_filters.searchQuery != null || _filters.category != null)
                          OutlinedButton.icon(
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _filters = const CropFilters();
                              });
                            },
                            icon: const Icon(Icons.clear),
                            label: const Text('Clear Search'),
                          ),
                        const SizedBox(height: 16),
                        // Show "List Your First Crop" button only for farmers when no filters
                        if (_filters.searchQuery == null && _filters.category == null)
                          Consumer(
                            builder: (context, ref, _) {
                              final userAsync = ref.watch(currentUserProvider);
                              final user = userAsync.value;
                              if (user?.role == UserRole.farmer) {
                                return FilledButton.icon(
                                  onPressed: () => context.push('/add-crop'),
                                  icon: const Icon(Icons.add),
                                  label: const Text('List Your First Crop'),
                                );
                              }
                              return const SizedBox.shrink();
                            },
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.68,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  if (index < crops.length) {
                    return CropCard(crop: crops[index]);
                  }
                  return null;
                },
                childCount: crops.length,
              ),
            ),
          ),

        // Loading indicator at bottom (infinite scroll loading)
        if (crops.isNotEmpty && crops.length >= _filters.limit)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Center(
                child: SizedBox(
                  height: 30,
                  width: 30,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
          ),
        
        // End of list indicator
        if (crops.isNotEmpty && crops.length < _filters.limit)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.check_circle,
                    color: Colors.green[700],
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'You\'ve seen all available crops',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
      ), // Close CustomScrollView
    ); // Close RefreshIndicator
  }

  Widget _buildLoadingState() {
    return const SkeletonCropList(itemCount: 6);
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.error_outline,
            size: 80,
            color: Colors.red,
          ),
          const SizedBox(height: 16),
          Text(
            'Error loading crops',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            error,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[600]),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _onRefresh,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
