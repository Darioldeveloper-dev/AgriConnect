import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'admin_layout.dart';
import '../../../application/providers/admin_dashboard_provider.dart';
import '../../../application/providers/app_providers.dart';
import '../../../domain/entities/user.dart' as domain;
import '../widgets/pagination_controls.dart';
import 'package:timeago/timeago.dart' as timeago;

/// Admin Users Management Screen - Completely Redesigned
/// Follows Material 3, Mobile-First, and ADMIN_IMPLEMENTATION_ROADMAP.md
class AdminUsersScreen extends ConsumerStatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends ConsumerState<AdminUsersScreen> {
  String _roleFilter = 'all';
  String _statusFilter = 'all';
  final _searchController = TextEditingController();
  Timer? _debounce;
  bool _isSearching = false;
  int _currentPage = 1;
  static const int _itemsPerPage = 50;

  int get _offset => (_currentPage - 1) * _itemsPerPage;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _goToPreviousPage() {
    if (_currentPage > 1) {
      setState(() => _currentPage--);
      ref.invalidate(adminUsersProvider);
    }
  }

  void _goToNextPage(int totalItems) {
    final totalPages = (totalItems / _itemsPerPage).ceil();
    if (_currentPage < totalPages) {
      setState(() => _currentPage++);
      ref.invalidate(adminUsersProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;

    return AdminLayout(
      currentRoute: '/admin/users',
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(adminUsersProvider);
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
                'User Management',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Manage registered farmers and buyers',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),

              // Filters Section
              if (isMobile)
                _buildMobileFilters(theme)
              else
                _buildDesktopFilters(theme),

              const SizedBox(height: 24),

              // Users List
              _buildUsersList(isMobile, theme),
            ],
          ),
        ),
      ),
    );
  }

  /// Mobile Filters (Vertical Layout)
  Widget _buildMobileFilters(ThemeData theme) {
    return Column(
      children: [
        // Search
        TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'Search by name or email...',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _isSearching
                ? const Padding(
                    padding: EdgeInsets.all(12.0),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : _searchController.text.isNotEmpty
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
          onChanged: (value) {
            setState(() => _isSearching = true);
            if (_debounce?.isActive ?? false) _debounce!.cancel();
            _debounce = Timer(const Duration(milliseconds: 500), () {
              setState(() => _isSearching = false);
            });
          },
        ),
        const SizedBox(height: 12),
        
        // Filters Row
        Row(
          children: [
            // Role Filter
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _roleFilter,
                decoration: InputDecoration(
                  labelText: 'Role',
                  prefixIcon: const Icon(Icons.people),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: theme.colorScheme.surfaceContainerHighest,
                ),
                items: const [
                  DropdownMenuItem(value: 'all', child: Text('All')),
                  DropdownMenuItem(value: 'farmer', child: Text('Farmers')),
                  DropdownMenuItem(value: 'buyer', child: Text('Buyers')),
                  DropdownMenuItem(value: 'admin', child: Text('Admins')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _roleFilter = value);
                  }
                },
              ),
            ),
            const SizedBox(width: 12),
            
            // Status Filter
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _statusFilter,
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
                  DropdownMenuItem(value: 'all', child: Text('All')),
                  DropdownMenuItem(value: 'active', child: Text('Active')),
                  DropdownMenuItem(value: 'suspended', child: Text('Suspended')),
                  DropdownMenuItem(value: 'banned', child: Text('Banned')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _statusFilter = value);
                  }
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Desktop Filters (Horizontal Layout)
  Widget _buildDesktopFilters(ThemeData theme) {
    return Row(
      children: [
        // Search
        Expanded(
          flex: 3,
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search by name or email...',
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
            onChanged: (value) {
              if (_debounce?.isActive ?? false) _debounce!.cancel();
              _debounce = Timer(const Duration(milliseconds: 300), () {
                setState(() {});
              });
            },
          ),
        ),
        const SizedBox(width: 16),
        
        // Role Filter
        SizedBox(
          width: 180,
          child: DropdownButtonFormField<String>(
            value: _roleFilter,
            decoration: InputDecoration(
              labelText: 'Role',
              prefixIcon: const Icon(Icons.people),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
              fillColor: theme.colorScheme.surfaceContainerHighest,
            ),
            items: const [
              DropdownMenuItem(value: 'all', child: Text('All Roles')),
              DropdownMenuItem(value: 'farmer', child: Text('Farmers')),
              DropdownMenuItem(value: 'buyer', child: Text('Buyers')),
              DropdownMenuItem(value: 'admin', child: Text('Admins')),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() => _roleFilter = value);
              }
            },
          ),
        ),
        const SizedBox(width: 16),
        
        // Status Filter
        SizedBox(
          width: 180,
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
              DropdownMenuItem(value: 'active', child: Text('Active')),
              DropdownMenuItem(value: 'suspended', child: Text('Suspended')),
              DropdownMenuItem(value: 'banned', child: Text('Banned')),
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

  /// Users List - Responsive (Cards on Mobile, Table on Desktop)
  Widget _buildUsersList(bool isMobile, ThemeData theme) {
    final usersAsync = ref.watch(adminUsersProvider(offset: _offset, limit: _itemsPerPage));
    final totalCountAsync = ref.watch(adminUsersCountProvider);

    return usersAsync.when(
      data: (users) {
        // Apply filters
        final filteredUsers = users.where((user) {
          final searchQuery = _searchController.text.toLowerCase();
          final matchesSearch = searchQuery.isEmpty ||
              user.name.toLowerCase().contains(searchQuery) ||
              user.email.toLowerCase().contains(searchQuery);
          
          final matchesRole = _roleFilter == 'all' || user.role.value == _roleFilter;
          
          // TODO: Add status filter when user status field is available
          
          return matchesSearch && matchesRole;
        }).toList();

        if (filteredUsers.isEmpty) {
          return _buildEmptyState(theme);
        }

        final totalCount = totalCountAsync.valueOrNull ?? 0;

        return Column(
          children: [
            if (isMobile)
              ..._buildMobileCards(filteredUsers, theme)
            else
              _buildDesktopTable(filteredUsers, theme),
            
            const SizedBox(height: 24),
            
            // Pagination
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

  /// Empty State
  Widget _buildEmptyState(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(64),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.people_outline,
                size: 64,
                color: theme.colorScheme.outline,
              ),
              const SizedBox(height: 16),
              Text(
                'No users found',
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

  /// Error State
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
                'Failed to load users',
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
                onPressed: () => ref.invalidate(adminUsersProvider),
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Mobile Cards Layout
  List<Widget> _buildMobileCards(List<domain.User> users, ThemeData theme) {
    return users.map((user) {
      return Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          onTap: () => _showUserDetails(user),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Name & Role Badge
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        user.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    _buildRoleBadge(user.role.displayName, theme),
                  ],
                ),
                const SizedBox(height: 8),
                
                // Email
                Row(
                  children: [
                    Icon(
                      Icons.email_outlined,
                      size: 16,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        user.email,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                
                // Joined Date
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      size: 16,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Joined ${timeago.format(user.createdAt)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                
                // Actions
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: () => _showUserDetails(user),
                      icon: const Icon(Icons.visibility, size: 18),
                      label: const Text('View'),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () => _showActionsMenu(user),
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

  /// Desktop Table Layout
  Widget _buildDesktopTable(List<domain.User> users, ThemeData theme) {
    return Card(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(
            theme.colorScheme.surfaceContainerHighest,
          ),
          columns: const [
            DataColumn(label: Text('Name')),
            DataColumn(label: Text('Email')),
            DataColumn(label: Text('Role')),
            DataColumn(label: Text('County')),
            DataColumn(label: Text('Joined')),
            DataColumn(label: Text('Actions')),
          ],
          rows: users.map((user) {
            return DataRow(
              cells: [
                // Name
                DataCell(
                  Text(
                    user.name,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
                
                // Email
                DataCell(Text(user.email)),
                
                // Role
                DataCell(_buildRoleBadge(user.role.displayName, theme)),
                
                // County
                DataCell(Text(user.locationCounty ?? 'Not set')),
                
                // Joined
                DataCell(Text(timeago.format(user.createdAt))),
                
                // Actions
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: () => _showUserDetails(user),
                        icon: const Icon(Icons.visibility),
                        tooltip: 'View Details',
                      ),
                      IconButton(
                        onPressed: () => _showActionsMenu(user),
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

  /// Role Badge Component
  Widget _buildRoleBadge(String role, ThemeData theme) {
    Color backgroundColor;
    Color textColor;
    IconData icon;

    switch (role.toLowerCase()) {
      case 'admin':
        backgroundColor = Colors.purple.shade50;
        textColor = Colors.purple.shade700;
        icon = Icons.admin_panel_settings;
        break;
      case 'farmer':
        backgroundColor = Colors.green.shade50;
        textColor = Colors.green.shade700;
        icon = Icons.agriculture;
        break;
      case 'buyer':
        backgroundColor = Colors.blue.shade50;
        textColor = Colors.blue.shade700;
        icon = Icons.shopping_bag;
        break;
      default:
        backgroundColor = theme.colorScheme.surfaceContainerHighest;
        textColor = theme.colorScheme.onSurfaceVariant;
        icon = Icons.person;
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
            role,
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

  /// Show User Details (Bottom Sheet on Mobile, Dialog on Desktop)
  Future<void> _showUserDetails(domain.User user) async {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;

    if (isMobile) {
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => _UserDetailsSheet(user: user),
      );
    } else {
      await showDialog(
        context: context,
        builder: (context) => Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600, maxHeight: 700),
            child: _UserDetailsContent(user: user),
          ),
        ),
      );
    }
  }

  /// Show Actions Menu
  Future<void> _showActionsMenu(domain.User user) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.warning),
              title: const Text('Warn User'),
              onTap: () => Navigator.pop(context, 'warn'),
            ),
            ListTile(
              leading: const Icon(Icons.block),
              title: const Text('Suspend User'),
              onTap: () => Navigator.pop(context, 'suspend'),
            ),
            ListTile(
              leading: const Icon(Icons.cancel, color: Colors.red),
              title: const Text('Ban User', style: TextStyle(color: Colors.red)),
              onTap: () => Navigator.pop(context, 'ban'),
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
        case 'warn':
          _warnUser(user);
          break;
        case 'suspend':
          _suspendUser(user);
          break;
        case 'ban':
          _banUser(user);
          break;
      }
    }
  }

  // Action Methods (Now Fully Functional)
  Future<void> _warnUser(domain.User user) async {
    final reasonController = TextEditingController();
    
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange),
            SizedBox(width: 8),
            Text('Warn User'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Send a warning to ${user.name}?'),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'Reason *',
                hintText: 'Why is this user being warned?',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
              autofocus: true,
            ),
            const SizedBox(height: 8),
            Text(
              '* Required',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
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
                  const SnackBar(
                    content: Text('Please provide a reason'),
                    backgroundColor: Colors.orange,
                  ),
                );
                return;
              }
              Navigator.pop(context, true);
            },
            style: FilledButton.styleFrom(
              backgroundColor: Colors.orange,
            ),
            child: const Text('Warn User'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final reason = reasonController.text.trim();
      try {
        final currentUser = await ref.read(currentUserProvider.future);
        final adminRepo = ref.read(adminRepositoryProvider);
        
        await adminRepo.warnUser(
          userId: user.id,
          adminId: currentUser!.id,
          reason: reason,
        );
        
        ref.invalidate(adminUsersProvider);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Warning sent to ${user.name}'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to warn user: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
    
    reasonController.dispose();
  }

  Future<void> _suspendUser(domain.User user) async {
    final reasonController = TextEditingController();
    String selectedDuration = '7'; // Default 7 days
    
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.block, color: Colors.orange),
              SizedBox(width: 8),
              Text('Suspend User'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Temporarily suspend ${user.name}?'),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: selectedDuration,
                decoration: const InputDecoration(
                  labelText: 'Duration',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: '1', child: Text('24 Hours')),
                  DropdownMenuItem(value: '7', child: Text('7 Days')),
                  DropdownMenuItem(value: '30', child: Text('30 Days')),
                  DropdownMenuItem(value: '90', child: Text('90 Days')),
                ],
                onChanged: (value) {
                  setState(() => selectedDuration = value!);
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: reasonController,
                decoration: const InputDecoration(
                  labelText: 'Reason *',
                  hintText: 'Why is this user being suspended?',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 8),
              Text(
                '* Required',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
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
                    const SnackBar(
                      content: Text('Please provide a reason'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                  return;
                }
                Navigator.pop(context, true);
              },
              style: FilledButton.styleFrom(
                backgroundColor: Colors.orange,
              ),
              child: const Text('Suspend'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && mounted) {
      final reason = reasonController.text.trim();
      final days = int.parse(selectedDuration);
      final until = DateTime.now().add(Duration(days: days));
      
      try {
        final currentUser = await ref.read(currentUserProvider.future);
        final adminRepo = ref.read(adminRepositoryProvider);
        
        await adminRepo.suspendUser(
          userId: user.id,
          adminId: currentUser!.id,
          reason: reason,
          until: until,
        );
        
        ref.invalidate(adminUsersProvider);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${user.name} suspended for $days days'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to suspend user: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
    
    reasonController.dispose();
  }

  Future<void> _banUser(domain.User user) async {
    final reasonController = TextEditingController();
    
    // First confirmation
    final proceed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.dangerous, color: Colors.red),
            SizedBox(width: 8),
            Text('Ban User Permanently?'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'You are about to permanently ban ${user.name}.',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red[200]!),
              ),
              child: const Row(
                children: [
                  Icon(Icons.warning, color: Colors.red, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'This action is PERMANENT and cannot be undone.',
                      style: TextStyle(
                        color: Colors.red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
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
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Continue'),
          ),
        ],
      ),
    );

    if (proceed != true) {
      return;
    }

    // Second confirmation with reason
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Ban ${user.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Provide a detailed reason for this permanent ban:'),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'Ban Reason *',
                hintText: 'Detailed explanation required',
                border: OutlineInputBorder(),
              ),
              maxLines: 4,
              autofocus: true,
            ),
            const SizedBox(height: 8),
            Text(
              '* This will be logged and visible to other admins',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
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
              if (reasonController.text.trim().length < 10) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please provide a detailed reason (min 10 characters)'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }
              Navigator.pop(context, true);
            },
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Ban Permanently'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final reason = reasonController.text.trim();
      
      try {
        final currentUser = await ref.read(currentUserProvider.future);
        final adminRepo = ref.read(adminRepositoryProvider);
        
        await adminRepo.banUser(
          userId: user.id,
          adminId: currentUser!.id,
          reason: reason,
        );
        
        ref.invalidate(adminUsersProvider);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${user.name} permanently banned'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to ban user: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
    
    reasonController.dispose();
  }
}

/// User Details Bottom Sheet (Mobile)
class _UserDetailsSheet extends StatelessWidget {
  final domain.User user;

  const _UserDetailsSheet({required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag Handle
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Flexible(
            child: _UserDetailsContent(user: user),
          ),
        ],
      ),
    );
  }
}

/// User Details Content (Shared between Dialog & Bottom Sheet)
class _UserDetailsContent extends StatelessWidget {
  final domain.User user;

  const _UserDetailsContent({required this.user});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Text(
            'User Details',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),

          // Avatar & Name
          Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: theme.colorScheme.primaryContainer,
                backgroundImage: user.avatarUrl != null
                    ? NetworkImage(user.avatarUrl!)
                    : null,
                child: user.avatarUrl == null
                    ? Text(
                        user.name.substring(0, 1).toUpperCase(),
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      user.role.displayName,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Details Cards
          _DetailCard(
            icon: Icons.email,
            label: 'Email',
            value: user.email,
          ),
          const SizedBox(height: 12),
          
          if (user.phone != null)
            _DetailCard(
              icon: Icons.phone,
              label: 'Phone',
              value: user.phone!,
            ),
          if (user.phone != null) const SizedBox(height: 12),

          _DetailCard(
            icon: Icons.location_on,
            label: 'Location',
            value: user.locationSubcounty != null
                ? '${user.locationSubcounty}, ${user.locationCounty}'
                : user.locationCounty ?? 'Not set',
          ),
          const SizedBox(height: 12),

          _DetailCard(
            icon: Icons.calendar_today,
            label: 'Joined',
            value: timeago.format(user.createdAt),
          ),

          const SizedBox(height: 24),

          // Close Button
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Detail Card Component
class _DetailCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: theme.colorScheme.primary,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
