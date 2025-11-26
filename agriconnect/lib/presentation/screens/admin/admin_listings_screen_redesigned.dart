import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'admin_layout.dart';
import '../../../application/providers/admin_dashboard_provider.dart';
import '../../../application/providers/app_providers.dart';
import '../../../domain/entities/crop.dart';
import '../widgets/pagination_controls.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:intl/intl.dart';

/// Admin Listings Management Screen - Redesigned
/// Material 3, Mobile-First, Follows ADMIN_IMPLEMENTATION_ROADMAP
class AdminListingsScreen extends ConsumerStatefulWidget {
  const AdminListingsScreen({super.key});

  @override
  ConsumerState<AdminListingsScreen> createState() => _AdminListingsScreenState();
}

class _AdminListingsScreenState extends ConsumerState<AdminListingsScreen> {
  String _statusFilter = 'all';
  final _searchController = TextEditingController();
  int _currentPage = 1;
  static const int _itemsPerPage = 50;

  int get _offset => (_currentPage - 1) * _itemsPerPage;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _goToPreviousPage() {
    if (_currentPage > 1) {
      setState(() => _currentPage--);
      ref.invalidate(adminListingsProvider);
    }
  }

  void _goToNextPage(int totalItems) {
    final totalPages = (totalItems / _itemsPerPage).ceil();
    if (_currentPage < totalPages) {
      setState(() => _currentPage++);
      ref.invalidate(adminListingsProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;

    return AdminLayout(
      currentRoute: '/admin/listings',
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(adminListingsProvider);
          await Future.delayed(const Duration(milliseconds: 500));
        },
        child: SingleChildScrollView(
          padding: EdgeInsets.all(isMobile ? 16 : 24),
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Text(
                'Listings Management',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Monitor and manage crop listings',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),

              // Stats Cards
              _buildStatsCards(),
              const SizedBox(height: 24),

              // Filters
              if (isMobile)
                _buildMobileFilters(theme)
              else
                _buildDesktopFilters(theme),
              const SizedBox(height: 24),

              // Listings
              _buildListingsList(isMobile, theme),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatsCards() {
    final theme = Theme.of(context);
    final listingsCountAsync = ref.watch(adminListingsCountProvider);
    
    return listingsCountAsync.when(
      data: (totalCount) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final isMobile = constraints.maxWidth < 600;
            final crossAxisCount = isMobile ? 2 : 4;
            
            return GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: crossAxisCount,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: isMobile ? 1.5 : 2.5,
              children: [
                _StatCard(
                  label: 'Total Listings',
                  value: totalCount.toString(),
                  icon: Icons.inventory_2,
                  color: theme.colorScheme.primary,
                ),
                _StatCard(
                  label: 'Active',
                  value: '-',
                  icon: Icons.check_circle,
                  color: Colors.green,
                ),
                _StatCard(
                  label: 'Expired',
                  value: '-',
                  icon: Icons.schedule,
                  color: Colors.orange,
                ),
                _StatCard(
                  label: 'Sold',
                  value: '-',
                  icon: Icons.shopping_bag,
                  color: Colors.purple,
                ),
              ],
            );
          },
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _buildMobileFilters(ThemeData theme) {
    return Column(
      children: [
        TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'Search by crop name or farmer...',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {});
                    },
                  )
                : null,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            filled: true,
            fillColor: theme.colorScheme.surfaceContainerHighest,
          ),
          onChanged: (value) => setState(() {}),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _statusFilter,
          decoration: InputDecoration(
            labelText: 'Status',
            prefixIcon: const Icon(Icons.filter_list),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            filled: true,
            fillColor: theme.colorScheme.surfaceContainerHighest,
          ),
          items: const [
            DropdownMenuItem(value: 'all', child: Text('All Status')),
            DropdownMenuItem(value: 'available', child: Text('Available')),
            DropdownMenuItem(value: 'sold', child: Text('Sold')),
            DropdownMenuItem(value: 'expired', child: Text('Expired')),
          ],
          onChanged: (value) {
            if (value != null) {
              setState(() => _statusFilter = value);
            }
          },
        ),
      ],
    );
  }

  Widget _buildDesktopFilters(ThemeData theme) {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search by crop name or farmer...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: theme.colorScheme.surfaceContainerHighest,
            ),
            onChanged: (value) => setState(() {}),
          ),
        ),
        const SizedBox(width: 16),
        SizedBox(
          width: 200,
          child: DropdownButtonFormField<String>(
            value: _statusFilter,
            decoration: InputDecoration(
              labelText: 'Status',
              prefixIcon: const Icon(Icons.filter_list),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: theme.colorScheme.surfaceContainerHighest,
            ),
            items: const [
              DropdownMenuItem(value: 'all', child: Text('All Status')),
              DropdownMenuItem(value: 'available', child: Text('Available')),
              DropdownMenuItem(value: 'sold', child: Text('Sold')),
              DropdownMenuItem(value: 'expired', child: Text('Expired')),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() => _statusFilter = value);
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _buildListingsList(bool isMobile, ThemeData theme) {
    final listingsAsync = ref.watch(adminListingsProvider(offset: _offset, limit: _itemsPerPage));
    final totalCountAsync = ref.watch(adminListingsCountProvider);

    return listingsAsync.when(
      data: (listings) {
        final filteredListings = listings.where((listing) {
          final searchQuery = _searchController.text.toLowerCase();
          final matchesSearch = searchQuery.isEmpty ||
              listing.name.toLowerCase().contains(searchQuery);
          
          final matchesStatus = _statusFilter == 'all' || 
              listing.status == _statusFilter;
          
          return matchesSearch && matchesStatus;
        }).toList();

        if (filteredListings.isEmpty) {
          return _buildEmptyState(theme);
        }

        final totalCount = totalCountAsync.valueOrNull ?? 0;

        return Column(
          children: [
            if (isMobile)
              ..._buildMobileCards(filteredListings, theme)
            else
              _buildDesktopTable(filteredListings, theme),
            
            const SizedBox(height: 24),
            
            PaginationControls(
              currentPage: _currentPage,
              totalItems: totalCount,
              itemsPerPage: _itemsPerPage,
              isMobile: isMobile,
              onPrevious: _goToPreviousPage,
              onNext: () => _goToNextPage(totalCount),
            ),
          ],
        );
      },
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(64),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (error, stack) => _buildErrorState(error.toString(), theme),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(64),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.inventory_2_outlined,
                size: 64,
                color: theme.colorScheme.outline,
              ),
              const SizedBox(height: 16),
              Text(
                'No listings found',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'Try adjusting your filters',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(String error, ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(48),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.error_outline,
                size: 64,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                'Failed to load listings',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                error,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () => ref.invalidate(adminListingsProvider),
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildMobileCards(List<Crop> listings, ThemeData theme) {
    return listings.map((crop) {
      return Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          onTap: () => context.push('/crop/${crop.id}'),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        crop.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    _buildStatusBadge(crop.status, theme),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.person_outline,
                      size: 16,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Farmer: Loading...',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      size: 16,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Posted ${timeago.format(crop.createdAt)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: () => context.push('/crop/${crop.id}'),
                      icon: const Icon(Icons.visibility, size: 18),
                      label: const Text('View'),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () => _showActionsMenu(crop),
                      icon: const Icon(Icons.more_vert),
                      tooltip: 'More actions',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }).toList();
  }

  Widget _buildDesktopTable(List<Crop> listings, ThemeData theme) {
    return Card(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(
            theme.colorScheme.surfaceContainerHighest,
          ),
          columns: const [
            DataColumn(label: Text('Crop Name')),
            DataColumn(label: Text('Farmer')),
            DataColumn(label: Text('Price')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Posted')),
            DataColumn(label: Text('Actions')),
          ],
          rows: listings.map((crop) {
            final currencyFormat = NumberFormat.currency(symbol: 'KSh ', decimalDigits: 0);
            
            return DataRow(
              cells: [
                DataCell(
                  Text(
                    crop.name,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
                DataCell(Text('Loading...')),
                DataCell(Text(currencyFormat.format(crop.pricePerUnit))),
                DataCell(_buildStatusBadge(crop.status, theme)),
                DataCell(Text(timeago.format(crop.createdAt))),
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: () => context.push('/crop/${crop.id}'),
                        icon: const Icon(Icons.visibility),
                        tooltip: 'View Details',
                      ),
                      IconButton(
                        onPressed: () => _showActionsMenu(crop),
                        icon: const Icon(Icons.more_vert),
                        tooltip: 'More Actions',
                      ),
                    ],
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status, ThemeData theme) {
    Color backgroundColor;
    Color textColor;
    IconData icon;

    switch (status.toLowerCase()) {
      case 'available':
        backgroundColor = Colors.green.shade50;
        textColor = Colors.green.shade700;
        icon = Icons.check_circle;
        break;
      case 'sold':
        backgroundColor = Colors.purple.shade50;
        textColor = Colors.purple.shade700;
        icon = Icons.shopping_bag;
        break;
      case 'expired':
        backgroundColor = Colors.orange.shade50;
        textColor = Colors.orange.shade700;
        icon = Icons.schedule;
        break;
      default:
        backgroundColor = theme.colorScheme.surfaceContainerHighest;
        textColor = theme.colorScheme.onSurfaceVariant;
        icon = Icons.help_outline;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: textColor),
          const SizedBox(width: 4),
          Text(
            status.toUpperCase(),
            style: TextStyle(
              color: textColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showActionsMenu(Crop crop) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.visibility),
              title: const Text('View Details'),
              onTap: () => Navigator.pop(context, 'view'),
            ),
            ListTile(
              leading: const Icon(Icons.star),
              title: const Text('Feature Listing'),
              onTap: () => Navigator.pop(context, 'feature'),
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Remove Listing', style: TextStyle(color: Colors.red)),
              onTap: () => Navigator.pop(context, 'remove'),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.close),
              title: const Text('Cancel'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );

    if (action != null && mounted) {
      switch (action) {
        case 'view':
          context.push('/crop/${crop.id}');
          break;
        case 'feature':
          _featureListing(crop);
          break;
        case 'remove':
          _removeListing(crop);
          break;
      }
    }
  }

  Future<void> _featureListing(Crop crop) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Feature Listing'),
        content: Text('Feature "${crop.name}" on the homepage?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Feature'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        final currentUser = await ref.read(currentUserProvider.future);
        final adminRepo = ref.read(adminRepositoryProvider);
        
        await adminRepo.featureListing(
          listingId: crop.id,
          adminId: currentUser!.id,
        );
        
        ref.invalidate(adminListingsProvider);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('"${crop.name}" featured successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to feature listing: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _removeListing(Crop crop) async {
    final reasonController = TextEditingController();
    
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Listing'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning, color: Colors.red[700], size: 20),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'This will permanently remove the listing',
                      style: TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text('Remove "${crop.name}"?'),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Reason (required)',
                hintText: 'e.g., Violates policy, spam, inappropriate content',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (reasonController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Reason is required')),
                );
                return;
              }
              Navigator.pop(context, true);
            },
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        final currentUser = await ref.read(currentUserProvider.future);
        final adminRepo = ref.read(adminRepositoryProvider);
        
        await adminRepo.removeListing(
          listingId: crop.id,
          adminId: currentUser!.id,
          reason: reasonController.text.trim(),
        );
        
        ref.invalidate(adminListingsProvider);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('"${crop.name}" removed successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to remove listing: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
    
    reasonController.dispose();
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
              ],
            ),
            const Spacer(),
            Text(
              value,
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
