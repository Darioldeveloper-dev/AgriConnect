import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'admin_layout.dart';
import '../../../application/providers/admin_dashboard_provider.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/responsive.dart';

class AdminAnalyticsScreen extends ConsumerStatefulWidget {
  const AdminAnalyticsScreen({super.key});

  @override
  ConsumerState<AdminAnalyticsScreen> createState() => _AdminAnalyticsScreenState();
}

class _AdminAnalyticsScreenState extends ConsumerState<AdminAnalyticsScreen> {
  int _selectedDays = 7;

  @override
  Widget build(BuildContext context) {
    final analyticsAsync = ref.watch(adminAnalyticsDataProvider(days: _selectedDays));
    final statsAsync = ref.watch(adminDashboardStatsProvider);

    final theme = Theme.of(context);
    
    return AdminLayout(
      currentRoute: '/admin/analytics',
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Analytics & Insights',
              style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
            ),
            const SizedBox(height: 24),

            // Time Period Selector
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('7 Days'),
                  selected: _selectedDays == 7,
                  onSelected: (selected) => setState(() => _selectedDays = 7),
                ),
                ChoiceChip(
                  label: const Text('30 Days'),
                  selected: _selectedDays == 30,
                  onSelected: (selected) => setState(() => _selectedDays = 30),
                ),
                ChoiceChip(
                  label: const Text('90 Days'),
                  selected: _selectedDays == 90,
                  onSelected: (selected) => setState(() => _selectedDays = 90),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Charts Row
            analyticsAsync.when(
              data: (analytics) {
                return LayoutBuilder(
                  builder: (context, constraints) {
                    final isMobile = constraints.maxWidth < 600;
                    if (isMobile) {
                      return Column(
                        children: [
                          _ChartCard(
                      title: 'User Registrations',
                      subtitle: statsAsync.hasValue 
                          ? '${statsAsync.value!.newUsers30d} new users this month'
                          : 'Loading...',
                      child: Container(
                        height: 200,
                        padding: const EdgeInsets.all(16),
                        child: analytics.userRegistrations.isEmpty
                            ? Center(
                                child: Text(
                                  'No registration data available',
                                  style: TextStyle(
                                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                                    fontSize: ResponsiveBreakpoints.textSizeBody,
                                  ),
                                ),
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.spaceAround,
                                children: analytics.userRegistrations.take(7).map((metric) {
                                  final maxCount = analytics.userRegistrations.map((m) => m.count).reduce((a, b) => a > b ? a : b);
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 4),
                                    child: Row(
                                      children: [
                                        SizedBox(
                                          width: 80,
                                          child: Text(
                                            DateFormat('MMM d').format(metric.date),
                                            style: TextStyle(
                                              fontSize: ResponsiveBreakpoints.textSizeBody,
                                              color: Theme.of(context).colorScheme.onSurface,
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          child: Container(
                                            height: 28,
                                            decoration: BoxDecoration(
                                              color: Theme.of(context).colorScheme.primary,
                                              borderRadius: BorderRadius.circular(ResponsiveBreakpoints.borderRadiusSmall),
                                            ),
                                            constraints: BoxConstraints(
                                              maxWidth: maxCount > 0 ? (metric.count / maxCount) * 250 : 0,
                                            ),
                                            alignment: Alignment.centerRight,
                                            padding: const EdgeInsets.only(right: 12),
                                            child: Text(
                                              '${metric.count}',
                                              style: TextStyle(
                                                fontSize: ResponsiveBreakpoints.textSizeBody,
                                                fontWeight: FontWeight.w600,
                                                color: Theme.of(context).colorScheme.onPrimary,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                      ),
                    ),
                        const SizedBox(height: 16),
                        _ChartCard(
                          title: 'Listings Created',
                          subtitle: statsAsync.hasValue
                              ? '${statsAsync.value!.newListings7d} new listings this week'
                              : 'Loading...',
                          child: Container(
                            height: 200,
                            padding: const EdgeInsets.all(16),
                            child: analytics.listingsCreated.isEmpty
                                ? Center(
                                    child: Text(
                                      'No listings data available',
                                      style: TextStyle(
                                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                                        fontSize: ResponsiveBreakpoints.textSizeBody,
                                      ),
                                    ),
                                  )
                                : Column(
                                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                                    children: analytics.listingsCreated.take(7).map((metric) {
                                      final maxCount = analytics.listingsCreated.map((m) => m.count).reduce((a, b) => a > b ? a : b);
                                      return Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 4),
                                        child: Row(
                                          children: [
                                            SizedBox(
                                              width: 80,
                                              child: Text(
                                                DateFormat('MMM d').format(metric.date),
                                                style: TextStyle(
                                                  fontSize: ResponsiveBreakpoints.textSizeBody,
                                                  color: Theme.of(context).colorScheme.onSurface,
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              child: Container(
                                                height: 28,
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFF10B981),
                                                  borderRadius: BorderRadius.circular(ResponsiveBreakpoints.borderRadiusSmall),
                                                ),
                                                constraints: BoxConstraints(
                                                  maxWidth: maxCount > 0 ? (metric.count / maxCount) * 250 : 0,
                                                ),
                                                alignment: Alignment.centerRight,
                                                padding: const EdgeInsets.only(right: 12),
                                                child: Text(
                                                  '${metric.count}',
                                                  style: TextStyle(
                                                    fontSize: ResponsiveBreakpoints.textSizeBody,
                                                    fontWeight: FontWeight.w600,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }).toList(),
                                  ),
                          ),
                        ),
                        ],
                      );
                    }
                    return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _ChartCard(
                          title: 'User Registrations',
                          subtitle: statsAsync.hasValue 
                              ? '${statsAsync.value!.newUsers30d} new users this month'
                              : 'Loading...',
                          child: Container(
                            height: 200,
                            padding: const EdgeInsets.all(16),
                            child: analytics.userRegistrations.isEmpty
                                ? Center(
                                    child: Text(
                                      'No registration data available',
                                      style: TextStyle(
                                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                                        fontSize: ResponsiveBreakpoints.textSizeBody,
                                      ),
                                    ),
                                  )
                                : Column(
                                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                                    children: analytics.userRegistrations.take(7).map((metric) {
                                      final maxCount = analytics.userRegistrations.map((m) => m.count).reduce((a, b) => a > b ? a : b);
                                      return Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 4),
                                        child: Row(
                                          children: [
                                            SizedBox(
                                              width: 80,
                                              child: Text(
                                                DateFormat('MMM d').format(metric.date),
                                                style: TextStyle(
                                                  fontSize: ResponsiveBreakpoints.textSizeBody,
                                                  color: Theme.of(context).colorScheme.onSurface,
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              child: Container(
                                                height: 28,
                                                decoration: BoxDecoration(
                                                  color: Theme.of(context).colorScheme.primary,
                                                  borderRadius: BorderRadius.circular(ResponsiveBreakpoints.borderRadiusSmall),
                                                ),
                                                constraints: BoxConstraints(
                                                  maxWidth: maxCount > 0 ? (metric.count / maxCount) * 250 : 0,
                                                ),
                                                alignment: Alignment.centerRight,
                                                padding: const EdgeInsets.only(right: 12),
                                                child: Text(
                                                  '${metric.count}',
                                                  style: TextStyle(
                                                    fontSize: ResponsiveBreakpoints.textSizeBody,
                                                    fontWeight: FontWeight.w600,
                                                    color: Theme.of(context).colorScheme.onPrimary,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }).toList(),
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _ChartCard(
                          title: 'Listings Created',
                          subtitle: statsAsync.hasValue
                              ? '${statsAsync.value!.newListings7d} new listings this week'
                              : 'Loading...',
                          child: Container(
                            height: 200,
                            padding: const EdgeInsets.all(16),
                            child: analytics.listingsCreated.isEmpty
                                ? Center(
                                    child: Text(
                                      'No listings data available',
                                      style: TextStyle(
                                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                                        fontSize: ResponsiveBreakpoints.textSizeBody,
                                      ),
                                    ),
                                  )
                                : Column(
                                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                                    children: analytics.listingsCreated.take(7).map((metric) {
                                      final maxCount = analytics.listingsCreated.map((m) => m.count).reduce((a, b) => a > b ? a : b);
                                      return Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 4),
                                        child: Row(
                                          children: [
                                            SizedBox(
                                              width: 80,
                                              child: Text(
                                                DateFormat('MMM d').format(metric.date),
                                                style: TextStyle(
                                                  fontSize: ResponsiveBreakpoints.textSizeBody,
                                                  color: Theme.of(context).colorScheme.onSurface,
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              child: Container(
                                                height: 28,
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFF10B981),
                                                  borderRadius: BorderRadius.circular(ResponsiveBreakpoints.borderRadiusSmall),
                                                ),
                                                constraints: BoxConstraints(
                                                  maxWidth: maxCount > 0 ? (metric.count / maxCount) * 250 : 0,
                                                ),
                                                alignment: Alignment.centerRight,
                                                padding: const EdgeInsets.only(right: 12),
                                                child: Text(
                                                  '${metric.count}',
                                                  style: TextStyle(
                                                    fontSize: ResponsiveBreakpoints.textSizeBody,
                                                    fontWeight: FontWeight.w600,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }).toList(),
                                  ),
                          ),
                        ),
                      ),
                      ],
                    );
                  },
                );
              },
              loading: () => const Center(child: Padding(padding: EdgeInsets.all(48), child: CircularProgressIndicator())),
              error: (error, stack) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(48),
                  child: Column(
                    children: [
                      Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
                      const SizedBox(height: 16),
                      Text('Error loading analytics', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text(error.toString(), style: TextStyle(color: Colors.grey[600]), textAlign: TextAlign.center),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;

  _ChartCard({
    Key? key,
    required this.title,
    required this.subtitle,
    required this.child,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(ResponsiveBreakpoints.borderRadiusMedium),
        border: Border.all(
          color: theme.dividerColor,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.all(ResponsiveBreakpoints.paddingDesktop),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontSize: ResponsiveBreakpoints.textSizeTitle,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontSize: ResponsiveBreakpoints.textSizeBody,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _CategoryBar extends StatelessWidget {
  final String category;
  final int count;
  final Color color;

  const _CategoryBar(this.category, this.count, this.color);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(category, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text('$count listings', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
            ],
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: count / 300,
            backgroundColor: Colors.grey[200],
            color: color,
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      ),
    );
  }
}
