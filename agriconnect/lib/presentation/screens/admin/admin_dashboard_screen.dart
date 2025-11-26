import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'admin_layout.dart';
import '../../../application/providers/admin_dashboard_provider.dart';
import '../../../core/constants/responsive.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../widgets/admin_status_badge.dart';

// State provider for last refresh time
final lastRefreshTimeProvider = StateProvider<DateTime?>((ref) => null);

/// Admin Dashboard - Main landing page for admins
class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    
    return AdminLayout(
      currentRoute: '/admin',
      child: Container(
        color: theme.colorScheme.surface,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final padding = ResponsiveHelper.getPadding(constraints.maxWidth);
            final constrainedWidth = ResponsiveHelper.constrainWidth(constraints.maxWidth);
            
            return Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: constrainedWidth),
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(padding),
                  child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Admin Dashboard',
                          style: theme.textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.onSurface,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Overview of your platform activity',
                          style: theme.textTheme.bodyLarge?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Consumer(
                          builder: (context, ref, _) {
                            final lastRefresh = ref.watch(lastRefreshTimeProvider);
                            if (lastRefresh != null) {
                              final now = DateTime.now();
                              final difference = now.difference(lastRefresh);
                              String timeAgo;
                              if (difference.inMinutes < 1) {
                                timeAgo = 'just now';
                              } else if (difference.inMinutes < 60) {
                                timeAgo = '${difference.inMinutes}m ago';
                              } else {
                                timeAgo = '${difference.inHours}h ago';
                              }
                              return Text(
                                'Last updated: $timeAgo',
                                style: theme.textTheme.bodySmall?.copyWith(
                                      fontSize: 13,
                                      color: theme.colorScheme.onSurfaceVariant,
                                      fontStyle: FontStyle.italic,
                                    ),
                              );
                            }
                            return const SizedBox.shrink();
                          },
                        ),
                      ],
                    ),
                  ),
                  IconButton.filled(
                    onPressed: () {
                      ref.read(lastRefreshTimeProvider.notifier).state = DateTime.now();
                      ref.invalidate(adminDashboardStatsProvider);
                      ref.invalidate(adminListingsProvider);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Refreshing data...'),
                          duration: Duration(seconds: 1),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    icon: const Icon(Icons.refresh),
                    tooltip: 'Refresh Data',
                  ),
                ],
              ),
              const SizedBox(height: 32),
            
            // Metric Cards
            const _MetricCardsSection(),
            const SizedBox(height: 24),
            
            // Quick Actions
            _QuickActionsSection(),
            const SizedBox(height: 24),
            
            // Recent Activity Table
            _RecentActivitySection(),
          ],
                ),
              ),
            ),
          );
        },
      ),
      ),
    );
  }
}

/// Metric Cards Section
class _MetricCardsSection extends ConsumerWidget {
  const _MetricCardsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(adminDashboardStatsProvider);

    // Set initial refresh time when data loads
    statsAsync.whenData((data) {
      final lastRefresh = ref.read(lastRefreshTimeProvider);
      if (lastRefresh == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          ref.read(lastRefreshTimeProvider.notifier).state = DateTime.now();
        });
      }
    });

    return statsAsync.when(
      data: (stats) => LayoutBuilder(
        builder: (context, constraints) {
          final spacing = ResponsiveHelper.getCardSpacing(constraints.maxWidth);
          final isMobile = ResponsiveHelper.isMobile(constraints.maxWidth);
          
          // Use maxCrossAxisExtent for flexible card sizing
          double maxExtent = 250; // Smaller cards
          if (isMobile) {
            maxExtent = 150; // Even smaller on mobile
          }
          
          return GridView.builder(
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: maxExtent,
              crossAxisSpacing: spacing,
              mainAxisSpacing: spacing,
              childAspectRatio: 1.0, // Square cards - predictable
            ),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 4,
            itemBuilder: (context, index) {
              final cards = [
                _MetricCard(
                  title: 'Total Users',
                  value: stats.totalUsers.toString(),
                  change: stats.newUsers30d > 0 ? '+${stats.newUsers30d} this month' : 'No new users',
                  isPositive: true,
                  icon: Icons.people,
                  color: Colors.blue,
                ),
                _MetricCard(
                  title: 'Active Listings',
                  value: stats.activeListings.toString(),
                  change: stats.newListings7d > 0 ? '+${stats.newListings7d} this week' : 'No new listings',
                  isPositive: true,
                  icon: Icons.inventory,
                  color: Colors.green,
                ),
                _MetricCard(
                  title: 'Pending Reports',
                  value: stats.pendingReports.toString(),
                  change: stats.reports24h > 0 ? '${stats.reports24h} in last 24h' : 'No new reports',
                  isPositive: stats.pendingReports < 10,
                  icon: Icons.flag,
                  color: Colors.orange,
                ),
                _MetricCard(
                  title: 'Total Actions',
                  value: stats.totalActions.toString(),
                  change: 'Admin actions taken',
                  isPositive: true,
                  icon: Icons.admin_panel_settings,
                  color: Colors.purple,
                ),
              ];
              return cards[index];
            },
          );
        },
      ),
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (error, stack) {
        final theme = Theme.of(context);
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline, color: theme.colorScheme.error, size: ResponsiveBreakpoints.iconSizeLarge),
                const SizedBox(height: 16),
                Text(
                  'Error loading stats',
                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  error.toString(),
                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Individual Metric Card
class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String change;
  final bool isPositive;
  final IconData icon;
  final Color color;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.change,
    required this.isPositive,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = ResponsiveHelper.isMobile(screenWidth);
    
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 12 : 16,
        vertical: isMobile ? 12 : 16,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(ResponsiveBreakpoints.borderRadiusMedium),
        border: Border.all(
          color: theme.colorScheme.outlineVariant,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withOpacity(0.08),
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
            child: Icon(icon, color: color, size: 20),
          ),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                  fontSize: 12,
                ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const Spacer(),
        ],
      ),
    );
  }
}

/// Quick Actions Section
class _QuickActionsSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final isMobile = ResponsiveHelper.isMobile(constraints.maxWidth);
            final isTablet = ResponsiveHelper.isTablet(constraints.maxWidth);
            final spacing = ResponsiveHelper.getCardSpacing(constraints.maxWidth);
            
            int crossAxisCount = 4;
            if (isMobile) {
              crossAxisCount = 2;
            } else if (isTablet) {
              crossAxisCount = 3;
            }
            
            return GridView.builder(
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: isMobile ? 160 : 200,
                crossAxisSpacing: spacing,
                mainAxisSpacing: spacing,
                childAspectRatio: 0.9, // Slightly taller than square
              ),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: 4,
              itemBuilder: (context, index) {
                final actions = [
                  _QuickActionButton(
                    icon: Icons.flag,
                    label: 'Review Reports',
                    color: Colors.red,
                    onTap: () => context.go('/admin/reports'),
                  ),
                  _QuickActionButton(
                    icon: Icons.people,
                    label: 'Manage Users',
                    color: Colors.blue,
                    onTap: () => context.go('/admin/users'),
                  ),
                  _QuickActionButton(
                    icon: Icons.inventory,
                    label: 'Manage Listings',
                    color: Colors.green,
                    onTap: () => context.go('/admin/listings'),
                  ),
                  _QuickActionButton(
                    icon: Icons.analytics,
                    label: 'View Analytics',
                    color: Colors.purple,
                    onTap: () => context.go('/admin/analytics'),
                  ),
                ];
                return actions[index];
              },
            );
          },
        ),
      ],
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = ResponsiveHelper.isMobile(screenWidth);
    
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(ResponsiveBreakpoints.borderRadiusMedium),
        child: Ink(
          padding: EdgeInsets.symmetric(
            horizontal: isMobile ? 12 : 16,
            vertical: isMobile ? 16 : 20,
          ),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(ResponsiveBreakpoints.borderRadiusMedium),
            border: Border.all(
              color: theme.colorScheme.outlineVariant,
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: theme.colorScheme.shadow.withOpacity(0.08),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: EdgeInsets.all(isMobile ? 10 : 12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: isMobile ? 24 : 28),
            ),
            const SizedBox(height: 10),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: isMobile ? 13 : 14,
                  color: theme.colorScheme.onSurface,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

/// Recent Activity Table
class _RecentActivitySection extends ConsumerWidget {
  const _RecentActivitySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listingsAsync = ref.watch(adminListingsProvider(offset: 0, limit: 5));
    
    final theme = Theme.of(context);
    final padding = ResponsiveHelper.getPadding(MediaQuery.of(context).size.width);
    
    return Container(
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(ResponsiveBreakpoints.borderRadiusMedium),
        border: Border.all(
          color: theme.colorScheme.outlineVariant,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withOpacity(0.08),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Recent Listings',
                    style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Real-time data from database',
                    style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 13,
                          color: const Color(0xFF10B981),
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                ],
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () {
                  context.go('/admin/listings');
                },
                icon: const Icon(Icons.arrow_forward, size: 16),
                label: const Text('View All'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          listingsAsync.when(
            data: (listings) {
              final recentListings = listings.take(5).toList();
              
              if (recentListings.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'No listings yet',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                );
              }
              
              return LayoutBuilder(
                builder: (context, constraints) {
                  final isMobile = ResponsiveHelper.isMobile(constraints.maxWidth);
                  
                  if (isMobile) {
                    // Card layout for mobile
                    return Column(
                      children: recentListings.map((listing) {
                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        listing.cropName,
                                        style: theme.textTheme.titleSmall?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    _getStatusBadge(listing.status.value),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        listing.farmerName ?? 'Unknown',
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ),
                                    Text(
                                      CurrencyFormatter.formatWithUnit(listing.price, listing.unit.displayName),
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF10B981),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  }
                  
                  // Table layout for desktop
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth: constraints.maxWidth,
                      ),
                      child: Table(
                        columnWidths: const {
                          0: FlexColumnWidth(2.5),
                          1: FlexColumnWidth(2),
                          2: FlexColumnWidth(1.3),
                          3: FlexColumnWidth(1.5),
                          4: FlexColumnWidth(2),
                        },
                        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                    children: [
                      TableRow(
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(ResponsiveBreakpoints.borderRadiusSmall),
                        ),
                        children: const [
                          _TableHeader('Crop Name'),
                          _TableHeader('Farmer'),
                          _TableHeader('Price'),
                          _TableHeader('Quantity'),
                          _TableHeader('Status'),
                        ],
                      ),
                      ...recentListings.map((listing) => TableRow(
                            children: [
                              _TableCell(listing.cropName),
                              _TableCell(listing.farmerName ?? 'Unknown'),
                              _TableCell(CurrencyFormatter.formatWithUnit(listing.price, listing.unit.displayName)),
                              _TableCell('${listing.quantityAvailable} ${listing.unit.displayName}'),
                              _StatusCell(listing.status.value),
                            ],
                          )),
                    ],
                  ),
                    ),
                  );
                },
              );
            },
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (error, stack) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Failed to load listings',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TableHeader extends StatelessWidget {
  final String text;

  const _TableHeader(this.text);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Text(
        text,
        style: theme.textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.bold,
          fontSize: 13,
          color: theme.colorScheme.onSurface,
        ),
      ),
    );
  }
}

class _TableCell extends StatelessWidget {
  final String text;

  const _TableCell(this.text);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Text(
        text,
        style: theme.textTheme.bodyMedium?.copyWith(
          fontSize: 13,
          color: theme.colorScheme.onSurface,
        ),
      ),
    );
  }
}

/// Status cell using AdminStatusBadge
class _StatusCell extends StatelessWidget {
  final String status;

  const _StatusCell(this.status);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Align(
        alignment: Alignment.centerLeft,
        child: _getStatusBadge(status),
      ),
    );
  }

  Widget _getStatusBadge(String status) {
    switch (status.toLowerCase()) {
      case 'available':
        return AdminStatusBadge.active('Available');
      case 'sold':
        return AdminStatusBadge.info('Sold');
      case 'removed':
        return AdminStatusBadge.warning('Removed');
      case 'pending':
        return AdminStatusBadge.pending('Pending');
      default:
        return AdminStatusBadge.inactive(status);
    }
  }
}

// Helper function for mobile status badge
Widget _getStatusBadge(String status) {
  switch (status.toLowerCase()) {
    case 'available':
      return AdminStatusBadge.active('Available');
    case 'sold':
      return AdminStatusBadge.info('Sold');
    case 'removed':
      return AdminStatusBadge.warning('Removed');
    case 'pending':
      return AdminStatusBadge.pending('Pending');
    default:
      return AdminStatusBadge.inactive(status);
  }
}

