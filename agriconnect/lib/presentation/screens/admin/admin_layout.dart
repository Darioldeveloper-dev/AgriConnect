import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../domain/entities/user.dart';
import '../../../application/providers/app_providers.dart';
import '../../../application/providers/admin_reports_provider.dart';
import '../../../core/constants/responsive.dart';
import 'admin_notifications_dialog.dart';
import '../../widgets/admin_search_field.dart';

/// Admin layout wrapper with sidebar navigation
class AdminLayout extends ConsumerStatefulWidget {
  final Widget child;
  final String currentRoute;

  const AdminLayout({
    super.key,
    required this.child,
    required this.currentRoute,
  });

  @override
  ConsumerState<AdminLayout> createState() => _AdminLayoutState();
}

class _AdminLayoutState extends ConsumerState<AdminLayout> {
  bool _isSidebarCollapsed = false;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 768;

    return Scaffold(
      body: Row(
        children: [
          // Sidebar
          if (!isMobile)
            _Sidebar(
              isCollapsed: _isSidebarCollapsed,
              currentRoute: widget.currentRoute,
              onToggleCollapse: () {
                setState(() {
                  _isSidebarCollapsed = !_isSidebarCollapsed;
                });
              },
            ),
          // Main Content
          Expanded(
            child: Builder(
              builder: (scaffoldContext) => Column(
                children: [
                  _TopBar(
                    onMenuTap: isMobile
                        ? () {
                            Scaffold.of(scaffoldContext).openDrawer();
                          }
                        : null,
                  ),
                  Expanded(
                    child: widget.child,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      drawer: isMobile
          ? Drawer(
              child: _Sidebar(
                isCollapsed: false,
                currentRoute: widget.currentRoute,
                onToggleCollapse: () {},
              ),
            )
          : null,
    );
  }
}

/// Sidebar Navigation
class _Sidebar extends ConsumerWidget {
  final bool isCollapsed;
  final String currentRoute;
  final VoidCallback onToggleCollapse;

  const _Sidebar({
    required this.isCollapsed,
    required this.currentRoute,
    required this.onToggleCollapse,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final pendingReportsAsync = ref.watch(adminReportsProvider(status: 'pending'));
    final pendingCount = pendingReportsAsync.maybeWhen(
      data: (reports) => reports.length,
      orElse: () => 0,
    );

    return AnimatedContainer(
      duration: ResponsiveBreakpoints.animationStandard,
      curve: Curves.easeInOut,
      width: isCollapsed ? 70 : 250,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          right: BorderSide(color: theme.dividerColor),
        ),
      ),
      child: Column(
        children: [
          // Logo/Header
          Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(
                  Icons.admin_panel_settings,
                  color: theme.colorScheme.primary,
                  size: 32,
                ),
                if (!isCollapsed) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: AnimatedOpacity(
                      duration: ResponsiveBreakpoints.animationStandard,
                      curve: Curves.easeInOut,
                      opacity: isCollapsed ? 0.0 : 1.0,
                      child: Text(
                        'Admin Panel',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1),
          // Navigation Items
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                _NavItem(
                  icon: Icons.dashboard,
                  label: 'Dashboard',
                  route: '/admin',
                  currentRoute: currentRoute,
                  isCollapsed: isCollapsed,
                ),
                _NavItem(
                  icon: Icons.flag,
                  label: 'Reports',
                  route: '/admin/reports',
                  currentRoute: currentRoute,
                  isCollapsed: isCollapsed,
                  badge: pendingCount > 0 ? pendingCount.toString() : null,
                ),
                _NavItem(
                  icon: Icons.people,
                  label: 'Users',
                  route: '/admin/users',
                  currentRoute: currentRoute,
                  isCollapsed: isCollapsed,
                ),
                _NavItem(
                  icon: Icons.inventory,
                  label: 'Listings',
                  route: '/admin/listings',
                  currentRoute: currentRoute,
                  isCollapsed: isCollapsed,
                ),
                _NavItem(
                  icon: Icons.history,
                  label: 'Activity Log',
                  route: '/admin/activity',
                  currentRoute: currentRoute,
                  isCollapsed: isCollapsed,
                ),
                _NavItem(
                  icon: Icons.bar_chart,
                  label: 'Analytics',
                  route: '/admin/analytics',
                  currentRoute: currentRoute,
                  isCollapsed: isCollapsed,
                ),
                const Divider(height: 24, indent: 16, endIndent: 16),
                _NavItem(
                  icon: Icons.settings,
                  label: 'Settings',
                  route: '/admin/settings',
                  currentRoute: currentRoute,
                  isCollapsed: isCollapsed,
                ),
              ],
            ),
          ),
          // Collapse Toggle
          const Divider(height: 1),
          InkWell(
            onTap: onToggleCollapse,
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Icon(
                    isCollapsed ? Icons.chevron_right : Icons.chevron_left,
                    color: theme.colorScheme.onSurface,
                  ),
                  if (!isCollapsed) ...[
                    const SizedBox(width: 12),
                    AnimatedOpacity(
                      duration: ResponsiveBreakpoints.animationStandard,
                      curve: Curves.easeInOut,
                      opacity: isCollapsed ? 0.0 : 1.0,
                      child: Text(
                        'Collapse',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Individual Navigation Item
class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String route;
  final String currentRoute;
  final bool isCollapsed;
  final String? badge;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.route,
    required this.currentRoute,
    required this.isCollapsed,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isActive = currentRoute == route;

    return AnimatedScale(
      duration: ResponsiveBreakpoints.animationStandard,
      curve: Curves.easeInOut,
      scale: isCollapsed ? 0.95 : 1.0,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: ListTile(
        leading: Icon(
          icon,
          color: isActive
              ? theme.colorScheme.primary
              : theme.colorScheme.onSurface.withOpacity(0.6),
        ),
        title: isCollapsed
            ? null
            : AnimatedOpacity(
                duration: ResponsiveBreakpoints.animationStandard,
                curve: Curves.easeInOut,
                opacity: isCollapsed ? 0.0 : 1.0,
                child: Text(
                  label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: isActive
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurface,
                    fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ),
        trailing: isCollapsed
            ? null
            : (badge != null
                ? AnimatedOpacity(
                    duration: ResponsiveBreakpoints.animationStandard,
                    curve: Curves.easeInOut,
                    opacity: isCollapsed ? 0.0 : 1.0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        badge!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  )
                : null),
        selected: isActive,
        selectedTileColor: theme.colorScheme.primary.withOpacity(0.1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        onTap: () {
          print('Sidebar navigation tapped: $label -> $route');
          // Close drawer if we're in a drawer (mobile)
          if (Navigator.of(context).canPop()) {
            print('Closing drawer');
            Navigator.of(context).pop();
          }
          // Navigate to route
          print('Navigating to: $route');
          context.go(route);
        },
        ),
      ),
    );
  }
}

/// Top Bar with user actions
class _TopBar extends ConsumerStatefulWidget {
  final VoidCallback? onMenuTap;

  const _TopBar({this.onMenuTap});

  @override
  ConsumerState<_TopBar> createState() => _TopBarState();
}

class _TopBarState extends ConsumerState<_TopBar> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showMobileSearchDialog() {
    showDialog(
      context: context,
      builder: (context) => Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.of(context).pop(),
              tooltip: 'Close search',
            ),
            title: const Text('Search'),
            elevation: 0,
          ),
          body: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                AdminSearchField(
                  controller: _searchController,
                  hintText: 'Search admin panel...',
                  autofocus: true,
                  onChanged: (value) {
                    // TODO: Implement search functionality
                    // This can be connected to a search provider later
                    setState(() {});
                  },
                  onClear: () {
                    _searchController.clear();
                    setState(() {});
                  },
                ),
                const SizedBox(height: 16),
                if (_searchController.text.isEmpty)
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.search,
                            size: 64,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withOpacity(0.3),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Search users, listings, reports...',
                            style: Theme.of(context)
                                .textTheme
                                .bodyLarge
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withOpacity(0.5),
                                ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: Center(
                      child: Text(
                        'Search results for "${_searchController.text}" will appear here',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withOpacity(0.6),
                            ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final showSearch = screenWidth > 800;

    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          bottom: BorderSide(color: theme.dividerColor),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          if (widget.onMenuTap != null)
            IconButton(
              icon: const Icon(Icons.menu),
              onPressed: widget.onMenuTap,
            ),
          const Spacer(),
          // Mobile search icon
          if (!showSearch) ...[
            IconButton(
              icon: const Icon(Icons.search),
              onPressed: _showMobileSearchDialog,
              tooltip: 'Search',
            ),
            const SizedBox(width: 8),
          ],
          // Desktop search - only show on larger screens
          if (showSearch) ...[
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: theme.colorScheme.surfaceContainerHighest,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    isDense: true,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
          ],
          // Notifications - Open in dialog to keep admin context
          Consumer(
            builder: (context, ref, child) {
              // Watch unread count
              final unreadCountAsync = ref.watch(unreadNotificationsCountStreamProvider);
              
              return IconButton(
                icon: unreadCountAsync.when(
                  data: (count) => count > 0
                      ? Badge(
                          label: Text(count > 99 ? '99+' : '$count'),
                          child: const Icon(Icons.notifications_outlined),
                        )
                      : const Icon(Icons.notifications_outlined),
                  loading: () => const Icon(Icons.notifications_outlined),
                  error: (_, __) => const Icon(Icons.notifications_outlined),
                ),
                onPressed: () {
                  // Show dialog instead of navigating - keeps admin in context
                  showDialog(
                    context: context,
                    builder: (context) => const AdminNotificationsDialog(),
                  );
                },
                tooltip: 'Notifications',
                padding: const EdgeInsets.all(8),
                constraints: const BoxConstraints(),
              );
            },
          ),
          const SizedBox(width: 4),
          // User Menu
          PopupMenuButton<String>(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: theme.colorScheme.primary,
                    child: const Icon(Icons.person, size: 18, color: Colors.white),
                  ),
                  const SizedBox(width: 4),
                  const Icon(Icons.arrow_drop_down, size: 20),
                ],
              ),
            ),
            onSelected: (value) {
              if (value == 'logout') {
                context.go('/login');
              } else if (value == 'view_site') {
                context.go('/');
              } else if (value == 'profile') {
                context.go('/profile');
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'profile',
                child: Row(
                  children: [
                    Icon(Icons.person_outline, size: 18),
                    SizedBox(width: 8),
                    Text('My Profile'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'view_site',
                child: Row(
                  children: [
                    Icon(Icons.public, size: 18),
                    SizedBox(width: 8),
                    Text('View Site'),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, size: 18, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Logout', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
