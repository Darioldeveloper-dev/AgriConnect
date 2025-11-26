import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'admin_layout.dart';
import '../../../application/providers/admin_dashboard_provider.dart';
import '../../../application/providers/admin_user_actions_provider.dart';
import '../../../application/providers/app_providers.dart';
import '../../../domain/entities/user.dart' as domain;
import '../widgets/pagination_controls.dart';
import 'package:timeago/timeago.dart' as timeago;

class AdminUsersScreen extends ConsumerStatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends ConsumerState<AdminUsersScreen> {
  String _roleFilter = 'all';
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
    return AdminLayout(
      currentRoute: '/admin/users',
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(adminUsersProvider);
          // Wait a bit for the provider to refresh
          await Future.delayed(const Duration(milliseconds: 500));
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'User Management',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[900],
                    ),
              ),
              const SizedBox(height: 24),

            // Filters - Responsive
            LayoutBuilder(
              builder: (context, constraints) {
                final isMobile = constraints.maxWidth < 600;
                if (isMobile) {
                  return Column(
                    children: [
                      TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: 'Search users...',
                          prefixIcon: const Icon(Icons.search),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onChanged: (value) => setState(() {}),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _roleFilter,
                        decoration: InputDecoration(
                          labelText: 'Role',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'all', child: Text('All Roles')),
                          DropdownMenuItem(value: 'farmer', child: Text('Farmers')),
                          DropdownMenuItem(value: 'buyer', child: Text('Buyers')),
                          DropdownMenuItem(value: 'admin', child: Text('Admins')),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _roleFilter = value ?? 'all';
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
                      child: TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: 'Search users by name or email...',
                          prefixIcon: const Icon(Icons.search),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onChanged: (value) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _roleFilter,
                        decoration: InputDecoration(
                          labelText: 'Role',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'all', child: Text('All Roles')),
                          DropdownMenuItem(value: 'farmer', child: Text('Farmers')),
                          DropdownMenuItem(value: 'buyer', child: Text('Buyers')),
                          DropdownMenuItem(value: 'admin', child: Text('Admins')),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _roleFilter = value ?? 'all';
                          });
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),

            // Users Table
            _buildUsersTable(ref),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showUserDetails(BuildContext context, domain.User user) async {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;

    // Fetch user's listings count
    final userListings = await ref.read(cropRepositoryProvider).getCropsByFarmer(user.id);
    final totalListings = userListings.length;
    final activeListings = userListings.where((c) => c.status.value == 'available').length;
    final soldListings = userListings.where((c) => c.status.value == 'sold').length;
    final expiredListings = userListings.where((c) => c.status.value == 'expired').length;

    if (!context.mounted) return;

    if (isMobile) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) => DraggableScrollableSheet(
          initialChildSize: 0.9,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (context, scrollController) => Container(
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Expanded(
                  child: _UserDetailsContent(
                    user: user,
                    totalListings: totalListings,
                    activeListings: activeListings,
                    soldListings: soldListings,
                    expiredListings: expiredListings,
                    isMobile: true,
                    scrollController: scrollController,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } else {
      showDialog(
        context: context,
        builder: (context) => Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600, maxHeight: 700),
            child: _UserDetailsContent(
              user: user,
              totalListings: totalListings,
              activeListings: activeListings,
              soldListings: soldListings,
              expiredListings: expiredListings,
              isMobile: false,
            ),
          ),
        ),
      );
    }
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

  Widget _buildUsersTable(WidgetRef ref) {
    final usersAsync = ref.watch(adminUsersProvider(offset: _offset, limit: _itemsPerPage));
    final totalCountAsync = ref.watch(adminUsersCountProvider);

    return usersAsync.when(
      data: (users) {
        // Filter by search and role
        final filteredUsers = users.where((user) {
          final matchesSearch = _searchController.text.isEmpty ||
              user.name.toLowerCase().contains(_searchController.text.toLowerCase()) ||
              user.email.toLowerCase().contains(_searchController.text.toLowerCase());
          final matchesRole = _roleFilter == 'all' ||
              user.role.value == _roleFilter;
          return matchesSearch && matchesRole;
        }).toList();

        if (filteredUsers.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(48),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: Center(
              child: Column(
                children: [
                  Icon(Icons.people_outline, size: 64, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  Text('No users found', style: TextStyle(fontSize: 18, color: Colors.grey[600])),
                ],
              ),
            ),
          );
        }

        final totalCount = totalCountAsync.valueOrNull ?? 0;
        final screenWidth = MediaQuery.of(context).size.width;
        final isMobile = screenWidth < 600;

        return Column(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[300]!, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 15,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.green[700]!, Colors.green[600]!],
                      ),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(12),
                        topRight: Radius.circular(12),
                      ),
                    ),
                    child: Row(
                      children: [
                        Checkbox(
                          value: false,
                          onChanged: (v) {},
                          fillColor: WidgetStateProperty.all(Colors.white),
                          checkColor: Colors.green[700],
                        ),
                        const SizedBox(width: 8),
                        const SizedBox(width: 200, child: Text('Name', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 15))),
                        const SizedBox(width: 250, child: Text('Email', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 15))),
                        const SizedBox(width: 120, child: Text('Role', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 15))),
                        const SizedBox(width: 150, child: Text('Joined', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 15))),
                        const SizedBox(width: 120, child: Text('Actions', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 15))),
                      ],
                    ),
                  ),
                  ...filteredUsers.map((user) => _UserRow(
                    name: user.name,
                    email: user.email,
                    role: user.role.displayName,
                    joined: user.createdAt,
                    isActive: true,
                    onView: () => _showUserDetails(context, user),
                    onSuspend: () => _suspendUser(user.id, user.name),
                    onDelete: () => _deleteUser(user.id, user.name),
                  )),
                ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            // Pagination Controls
            _buildPaginationControls(totalCount, isMobile),
          ],
        );
      },
      loading: () => const Center(child: Padding(padding: EdgeInsets.all(48), child: CircularProgressIndicator())),
      error: (error, stack) => Container(
        padding: const EdgeInsets.all(48),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[200]!),
        ),
        child: Center(
          child: Column(
            children: [
              Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
              const SizedBox(height: 16),
              Text('Error loading users', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(error.toString(), style: TextStyle(color: Colors.grey[600]), textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _suspendUser(String userId, String userName) async {
    final duration = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Suspend User'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Suspend $userName?'),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(labelText: 'Duration'),
              items: const [
                DropdownMenuItem(value: '1', child: Text('1 Day')),
                DropdownMenuItem(value: '7', child: Text('7 Days')),
                DropdownMenuItem(value: '30', child: Text('30 Days')),
              ],
              onChanged: (v) {},
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, '7'),
            style: FilledButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('Suspend'),
          ),
        ],
      ),
    );

    if (duration != null && mounted) {
      try {
        final days = int.parse(duration);
        await ref.read(adminUserActionsProvider.notifier).suspendUser(
          userId: userId,
          reason: 'Suspended by admin',
          until: DateTime.now().add(Duration(days: days)),
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$userName suspended for $days days'), backgroundColor: Colors.orange),
          );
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

  Future<void> _deleteUser(String userId, String userName) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete User'),
        content: Text('Permanently delete $userName? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        await ref.read(adminUserActionsProvider.notifier).deleteUser(
          userId: userId,
          reason: 'Deleted by admin',
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$userName deleted'), backgroundColor: Colors.green),
          );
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
}

class _UserRow extends StatelessWidget {
  final String name;
  final String email;
  final String role;
  final DateTime joined;
  final bool isActive;
  final VoidCallback onView;
  final VoidCallback onSuspend;
  final VoidCallback onDelete;

  const _UserRow({
    required this.name,
    required this.email,
    required this.role,
    required this.joined,
    required this.isActive,
    required this.onView,
    required this.onSuspend,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
      ),
      child: Row(
        children: [
          Checkbox(value: false, onChanged: (v) {}),
          const SizedBox(width: 8),
          SizedBox(width: 200, child: Text(name, style: TextStyle(fontWeight: FontWeight.w600, color: Colors.grey[900], fontSize: 14))),
          SizedBox(width: 250, child: Text(email, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.grey[800], fontSize: 14))),
          SizedBox(width: 120, child: _RoleBadge(role)),
          SizedBox(width: 150, child: Text('${joined.day}/${joined.month}/${joined.year}', style: TextStyle(color: Colors.grey[700], fontSize: 14))),
          SizedBox(
            width: 120,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: isActive ? Colors.green : Colors.grey,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  isActive ? 'Active' : 'Inactive',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isActive ? Colors.green[700] : Colors.grey[700],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 120,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(Icons.visibility, size: 20, color: Colors.green[700]),
                  onPressed: onView,
                  tooltip: 'View Details',
                ),
                IconButton(
                  icon: const Icon(Icons.block, size: 18, color: Colors.orange),
                  onPressed: onSuspend,
                  tooltip: 'Suspend',
                ),
                IconButton(
                  icon: const Icon(Icons.delete, size: 18, color: Colors.red),
                  onPressed: onDelete,
                  tooltip: 'Delete',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UserDetailsContent extends ConsumerWidget {
  final domain.User user;
  final int totalListings;
  final int activeListings;
  final int soldListings;
  final int expiredListings;
  final bool isMobile;
  final ScrollController? scrollController;

  const _UserDetailsContent({
    required this.user,
    required this.totalListings,
    required this.activeListings,
    required this.soldListings,
    required this.expiredListings,
    required this.isMobile,
    this.scrollController,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header
        Container(
          padding: EdgeInsets.all(isMobile ? 16 : 24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.green[700]!, Colors.green[600]!],
            ),
            border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: isMobile ? 28 : 32,
                backgroundColor: Colors.white,
                child: Text(
                  user.name[0].toUpperCase(),
                  style: TextStyle(
                    fontSize: isMobile ? 24 : 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.green[700],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                    ),
                    Text(
                      user.email,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.white.withOpacity(0.9),
                          ),
                    ),
                  ],
                ),
              ),
              if (!isMobile)
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
            ],
          ),
        ),

        // Content
        Expanded(
          child: SingleChildScrollView(
            controller: scrollController,
            padding: EdgeInsets.all(isMobile ? 16 : 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Role Badge
                _RoleBadge(user.role.displayName),
                const SizedBox(height: 24),

                // Basic Info Section
                _SectionHeader('Basic Information'),
                const SizedBox(height: 12),
                _DetailRow('Name', user.name),
                _DetailRow('Email', user.email),
                if (user.phone != null && user.phone!.isNotEmpty)
                  _DetailRow('Phone', user.phone!),
                if (user.locationCounty != null)
                  _DetailRow('County', user.locationCounty!),
                if (user.locationSubcounty != null)
                  _DetailRow('Sub-County', user.locationSubcounty!),
                _DetailRow('Joined', timeago.format(user.createdAt)),
                const SizedBox(height: 24),

                // Listings Stats Section
                _SectionHeader('Listings Statistics'),
                const SizedBox(height: 12),
                _buildStatCard('Total Listings', totalListings, Icons.inventory, Colors.blue),
                const SizedBox(height: 8),
                _buildStatCard('Active', activeListings, Icons.check_circle, Colors.green),
                const SizedBox(height: 8),
                _buildStatCard('Sold', soldListings, Icons.shopping_bag, Colors.purple),
                const SizedBox(height: 8),
                _buildStatCard('Expired', expiredListings, Icons.schedule, Colors.orange),
                
                SizedBox(height: isMobile ? 100 : 24),
              ],
            ),
          ),
        ),

        // Actions
        Container(
          padding: EdgeInsets.all(isMobile ? 12 : 16),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Colors.grey[200]!)),
            boxShadow: [
              if (isMobile)
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
            ],
          ),
          child: isMobile
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _showWarnDialog(context, ref, user.id, user.name);
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.orange,
                        minimumSize: const Size.fromHeight(44),
                      ),
                      icon: const Icon(Icons.warning_amber),
                      label: const Text('Warn User'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _showSuspendDialog(context, ref, user.id, user.name);
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.deepOrange,
                        minimumSize: const Size.fromHeight(44),
                      ),
                      icon: const Icon(Icons.block),
                      label: const Text('Suspend User'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _showBanDialog(context, ref, user.id, user.name);
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        minimumSize: const Size.fromHeight(44),
                      ),
                      icon: const Icon(Icons.gavel),
                      label: const Text('Ban User'),
                    ),
                  ],
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Close'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _showWarnDialog(context, ref, user.id, user.name);
                      },
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.orange),
                      icon: const Icon(Icons.warning_amber, size: 18),
                      label: const Text('Warn'),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _showSuspendDialog(context, ref, user.id, user.name);
                      },
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.deepOrange),
                      icon: const Icon(Icons.block, size: 18),
                      label: const Text('Suspend'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _showBanDialog(context, ref, user.id, user.name);
                      },
                      style: FilledButton.styleFrom(backgroundColor: Colors.red),
                      icon: const Icon(Icons.gavel, size: 18),
                      label: const Text('Ban'),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildStatCard(String label, int count, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontWeight: FontWeight.w500, color: Colors.grey[700]),
            ),
          ),
          Text(
            count.toString(),
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  void _showWarnDialog(BuildContext context, WidgetRef ref, String userId, String userName) {
    final reasonController = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Warn User'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Issue warning to $userName?'),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Reason (required)',
                hintText: 'e.g., Posted misleading information',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (reasonController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Reason is required'), backgroundColor: Colors.red),
                );
                return;
              }
              Navigator.pop(dialogContext);
              try {
                await ref.read(adminUserActionsProvider.notifier).warnUser(
                      userId: userId,
                      reason: reasonController.text.trim(),
                    );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('$userName warned successfully'), backgroundColor: Colors.orange),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: ${e.toString()}'), backgroundColor: Colors.red),
                  );
                }
              }
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('Warn'),
          ),
        ],
      ),
    );
  }

  void _showSuspendDialog(BuildContext context, WidgetRef ref, String userId, String userName) {
    final reasonController = TextEditingController();
    String selectedDuration = '7';
    
    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Suspend User'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Suspend $userName temporarily?'),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: selectedDuration,
                decoration: InputDecoration(
                  labelText: 'Duration',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
                items: const [
                  DropdownMenuItem(value: '1', child: Text('24 hours')),
                  DropdownMenuItem(value: '7', child: Text('7 days')),
                  DropdownMenuItem(value: '30', child: Text('30 days')),
                ],
                onChanged: (value) {
                  setState(() {
                    selectedDuration = value!;
                  });
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: reasonController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Reason (required)',
                  hintText: 'e.g., Repeated policy violations',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (reasonController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Reason is required'), backgroundColor: Colors.red),
                  );
                  return;
                }
                Navigator.pop(dialogContext);
                try {
                  final days = int.parse(selectedDuration);
                  await ref.read(adminUserActionsProvider.notifier).suspendUser(
                        userId: userId,
                        reason: reasonController.text.trim(),
                        until: DateTime.now().add(Duration(days: days)),
                      );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('$userName suspended for $days days'), backgroundColor: Colors.deepOrange),
                    );
                  }
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error: ${e.toString()}'), backgroundColor: Colors.red),
                    );
                  }
                }
              },
              style: FilledButton.styleFrom(backgroundColor: Colors.deepOrange),
              child: const Text('Suspend'),
            ),
          ],
        ),
      ),
    );
  }

  void _showBanDialog(BuildContext context, WidgetRef ref, String userId, String userName) {
    final reasonController = TextEditingController();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.warning, color: Colors.red),
            const SizedBox(width: 12),
            const Text('Ban User'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red[200]!),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.red[700], size: 20),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'This is permanent. User will lose access immediately.',
                      style: TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text('Ban $userName permanently?'),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Reason (required)',
                hintText: 'e.g., Scam activity, repeated violations',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (reasonController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Reason is required'), backgroundColor: Colors.red),
                );
                return;
              }
              // Double confirmation
              final confirmed = await showDialog<bool>(
                context: dialogContext,
                builder: (ctx) => AlertDialog(
                  title: const Text('Final Confirmation'),
                  content: Text('Are you absolutely sure you want to permanently ban $userName?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      style: FilledButton.styleFrom(backgroundColor: Colors.red),
                      child: const Text('Yes, Ban User'),
                    ),
                  ],
                ),
              );
              
              if (confirmed != true) return;
              
              Navigator.pop(dialogContext);
              try {
                await ref.read(adminUserActionsProvider.notifier).banUser(
                      userId: userId,
                      reason: reasonController.text.trim(),
                    );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('$userName banned permanently'), backgroundColor: Colors.red),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: ${e.toString()}'), backgroundColor: Colors.red),
                  );
                }
              }
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Ban User'),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
          ),
    );
  }
}

class _RoleBadge extends StatelessWidget {
  final String role;

  const _RoleBadge(this.role);

  @override
  Widget build(BuildContext context) {
    final color = role == 'Farmer' ? Colors.green : Colors.blue;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color),
      ),
      child: Text(
        role,
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
