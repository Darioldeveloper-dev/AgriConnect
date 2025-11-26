import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'admin_layout.dart';
import '../../../application/providers/admin_reports_provider.dart';
import '../../../application/providers/admin_user_actions_provider.dart';
import '../../../application/providers/app_providers.dart';
import '../../../domain/entities/report.dart';
import '../../../infrastructure/repositories/admin_repository.dart';
import '../../../infrastructure/repositories/notification_repository_impl.dart';
import '../../../infrastructure/services/supabase_service.dart';
import 'package:timeago/timeago.dart' as timeago;

class AdminReportsScreen extends ConsumerStatefulWidget {
  const AdminReportsScreen({super.key});

  @override
  ConsumerState<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends ConsumerState<AdminReportsScreen> {
  String _statusFilter = 'all';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AdminLayout(
      currentRoute: '/admin/reports',
      child: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(adminReportsProvider);
          await Future.delayed(const Duration(milliseconds: 500));
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Reports Management',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 24),

            // Filters and Search
            LayoutBuilder(
              builder: (context, constraints) {
                final isMobile = constraints.maxWidth < 600;
                if (isMobile) {
                  return Column(
                    children: [
                      TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: 'Search reports...',
                          prefixIcon: const Icon(Icons.search),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onChanged: (value) => setState(() {}),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _statusFilter,
                        decoration: InputDecoration(
                          labelText: 'Status',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'all', child: Text('All')),
                          DropdownMenuItem(value: 'pending', child: Text('Pending')),
                          DropdownMenuItem(value: 'reviewing', child: Text('Reviewing')),
                          DropdownMenuItem(value: 'resolved', child: Text('Resolved')),
                          DropdownMenuItem(value: 'dismissed', child: Text('Dismissed')),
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
                      child: TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: 'Search reports...',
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
                        value: _statusFilter,
                        decoration: InputDecoration(
                          labelText: 'Status',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'all', child: Text('All')),
                          DropdownMenuItem(value: 'pending', child: Text('Pending')),
                          DropdownMenuItem(value: 'reviewing', child: Text('Reviewing')),
                          DropdownMenuItem(value: 'resolved', child: Text('Resolved')),
                          DropdownMenuItem(value: 'dismissed', child: Text('Dismissed')),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _statusFilter = value ?? 'all';
                          });
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),

            // Reports Table
            _buildReportsTable(ref),
            ],
          ),
        ),
      ),
    );
  }

  void _showReportDetails(BuildContext context, String reportId) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;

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
                  child: _ReportDetailsContent(
                    reportId: reportId,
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
            child: _ReportDetailsContent(
              reportId: reportId,
              isMobile: false,
            ),
          ),
        ),
      );
    }
  }

  Widget _buildReportsTable(WidgetRef ref) {
    final reportsAsync = ref.watch(adminReportsProvider(status: _statusFilter));

    return reportsAsync.when(
      data: (reports) {
        // Filter by search query if provided
        final filteredReports = reports.where((report) {
          if (_searchController.text.isEmpty) return true;
          final query = _searchController.text.toLowerCase();
          return report.reporterName.toLowerCase().contains(query) ||
                 report.cropTitle.toLowerCase().contains(query) ||
                 report.reason.toLowerCase().contains(query);
        }).toList();

        if (filteredReports.isEmpty) {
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
                  Icon(Icons.inbox_outlined, size: 64, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  Text(
                    'No reports found',
                    style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          );
        }

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Container(
            constraints: BoxConstraints(
              minWidth: MediaQuery.of(context).size.width - 48,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: Column(
            children: [
              // Table Header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    topRight: Radius.circular(12),
                  ),
                ),
                child: Row(
                  children: [
                    Checkbox(value: false, onChanged: (v) {}),
                    const SizedBox(width: 8),
                    const Expanded(flex: 2, child: Text('Reporter', style: TextStyle(fontWeight: FontWeight.bold))),
                    const Expanded(flex: 2, child: Text('Listing', style: TextStyle(fontWeight: FontWeight.bold))),
                    const Expanded(flex: 2, child: Text('Reason', style: TextStyle(fontWeight: FontWeight.bold))),
                    const Expanded(child: Text('Status', style: TextStyle(fontWeight: FontWeight.bold))),
                    const Expanded(child: Text('Date', style: TextStyle(fontWeight: FontWeight.bold))),
                    const SizedBox(width: 100, child: Text('Actions', style: TextStyle(fontWeight: FontWeight.bold))),
                  ],
                ),
              ),
              // Table Rows (Real Data)
              ...filteredReports.map((report) => _ReportRow(
                reportId: report.id,
                reporter: report.reporterName,
                listing: report.cropTitle,
                reason: report.reason,
                status: report.status,
                date: report.createdAt,
                onView: () => _showReportDetails(context, report.id),
                onResolve: () => _resolveReport(report.id),
                onDismiss: () => _dismissReport(report.id),
              )),
            ],
          ),
        ),
        );
      },
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(48.0),
          child: CircularProgressIndicator(),
        ),
      ),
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
              Text(
                'Error loading reports',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                error.toString(),
                style: TextStyle(color: Colors.grey[600]),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _resolveReport(String reportId) async {
    try {
      await ref.read(adminReportsProvider(status: _statusFilter).notifier).resolveReport(reportId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Report resolved successfully'), backgroundColor: Colors.green),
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

  Future<void> _dismissReport(String reportId) async {
    try {
      await ref.read(adminReportsProvider(status: _statusFilter).notifier).dismissReport(reportId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Report dismissed'), backgroundColor: Colors.orange),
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

class _ReportRow extends StatelessWidget {
  final String reportId;
  final String reporter;
  final String listing;
  final String reason;
  final String status;
  final DateTime date;
  final VoidCallback onView;
  final VoidCallback onResolve;
  final VoidCallback onDismiss;

  const _ReportRow({
    required this.reportId,
    required this.reporter,
    required this.listing,
    required this.reason,
    required this.status,
    required this.date,
    required this.onView,
    required this.onResolve,
    required this.onDismiss,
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
          Expanded(flex: 2, child: Text(reporter)),
          Expanded(flex: 2, child: Text(listing, overflow: TextOverflow.ellipsis)),
          Expanded(flex: 2, child: _ReasonChip(reason)),
          Expanded(child: _StatusBadge(status)),
          Expanded(child: Text('${date.day}/${date.month}/${date.year}')),
          SizedBox(
            width: 100,
            child: PopupMenuButton(
              itemBuilder: (context) => [
                PopupMenuItem(
                  onTap: onView,
                  child: const Row(
                    children: [Icon(Icons.visibility, size: 18), SizedBox(width: 8), Text('View')],
                  ),
                ),
                PopupMenuItem(
                  onTap: onResolve,
                  child: const Row(
                    children: [Icon(Icons.check, size: 18, color: Colors.green), SizedBox(width: 8), Text('Resolve')],
                  ),
                ),
                PopupMenuItem(
                  onTap: onDismiss,
                  child: const Row(
                    children: [Icon(Icons.close, size: 18, color: Colors.red), SizedBox(width: 8), Text('Dismiss')],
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

class _ReasonChip extends StatelessWidget {
  final String reason;

  const _ReasonChip(this.reason);

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (reason.toLowerCase()) {
      case 'scam':
        color = Colors.red;
        break;
      case 'misleading':
        color = Colors.orange;
        break;
      default:
        color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color),
      ),
      child: Text(
        reason,
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge(this.status);

  @override
  Widget build(BuildContext context) {
    Color color;
    IconData icon;
    switch (status.toLowerCase()) {
      case 'pending':
        color = Colors.orange;
        icon = Icons.pending;
        break;
      case 'reviewing':
        color = Colors.blue;
        icon = Icons.visibility;
        break;
      case 'resolved':
        color = Colors.green;
        icon = Icons.check_circle;
        break;
      case 'dismissed':
        color = Colors.grey;
        icon = Icons.cancel;
        break;
      default:
        color = Colors.grey;
        icon = Icons.help;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Text(
          status[0].toUpperCase() + status.substring(1),
          style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12),
        ),
      ],
    );
  }
}

class _ReportDetailsContent extends ConsumerWidget {
  final String reportId;
  final bool isMobile;
  final ScrollController? scrollController;

  const _ReportDetailsContent({
    required this.reportId,
    required this.isMobile,
    this.scrollController,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportAsync = ref.watch(reportDetailProvider(reportId));
    
    return reportAsync.when(
      data: (report) {
        if (report == null) {
          return const Center(child: Text('Report not found'));
        }
        
        return _buildReportContent(context, ref, report);
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 48, color: Colors.red[300]),
              const SizedBox(height: 16),
              Text('Error loading report', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(error.toString(), textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildReportContent(BuildContext context, WidgetRef ref, Report report) {
    return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              padding: EdgeInsets.all(isMobile ? 16 : 24),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
              ),
              child: Row(
                children: [
                  Icon(Icons.flag, size: isMobile ? 24 : 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Report Details',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        Text(
                          'ID: ${reportId.substring(0, 8)}...',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Colors.grey[600],
                              ),
                        ),
                      ],
                    ),
                  ),
                  if (!isMobile)
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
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
                    // Status Badge
                    _StatusBadge(report.status),
                    const SizedBox(height: 24),

                    // Reporter Section
                    _SectionHeader('Reporter Information'),
                    const SizedBox(height: 12),
                    _DetailRow('Name', report.reporterName),
                    _DetailRow('Email', report.reporterEmail),
                    const SizedBox(height: 24),

                    // Listing Section
                    _SectionHeader('Reported Listing'),
                    const SizedBox(height: 12),
                    _DetailRow('Listing', report.cropTitle),
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        context.push('/crop/${report.cropId}');
                      },
                      icon: const Icon(Icons.open_in_new, size: 18),
                      label: const Text('View Listing'),
                    ),
                    const SizedBox(height: 24),

                    // Report Details
                    _SectionHeader('Report Details'),
                    const SizedBox(height: 12),
                    _DetailRow('Reason', report.reason),
                    if (report.additionalDetails != null && report.additionalDetails!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Additional Details:',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey[300]!),
                        ),
                        child: Text(report.additionalDetails!),
                      ),
                    ],
                    const SizedBox(height: 12),
                    _DetailRow('Submitted', timeago.format(report.createdAt)),
                    if (report.reviewedAt != null)
                      _DetailRow('Reviewed', timeago.format(report.reviewedAt!)),
                    
                    // Quick Actions Section
                    if (report.status == 'pending' || report.status == 'reviewing') ...[
                      const SizedBox(height: 24),
                      _SectionHeader('Quick Actions'),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.orange[50],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.orange[200]!),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Take action on this report:',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: Colors.grey[800],
                              ),
                            ),
                            const SizedBox(height: 12),
                            if (isMobile) ...[
                              OutlinedButton.icon(
                                onPressed: () => _showRemoveListingFromReport(context, ref, report),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.red,
                                  minimumSize: const Size.fromHeight(40),
                                ),
                                icon: const Icon(Icons.delete_outline, size: 18),
                                label: const Text('Remove Listing'),
                              ),
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                onPressed: () => _showWarnFarmerFromReport(context, ref, report),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.orange,
                                  minimumSize: const Size.fromHeight(40),
                                ),
                                icon: const Icon(Icons.warning_amber, size: 18),
                                label: const Text('Warn Farmer'),
                              ),
                            ] else
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  OutlinedButton.icon(
                                    onPressed: () => _showRemoveListingFromReport(context, ref, report),
                                    style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                                    icon: const Icon(Icons.delete_outline, size: 18),
                                    label: const Text('Remove Listing'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () => _showWarnFarmerFromReport(context, ref, report),
                                    style: OutlinedButton.styleFrom(foregroundColor: Colors.orange),
                                    icon: const Icon(Icons.warning_amber, size: 18),
                                    label: const Text('Warn Farmer'),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ],
                    
                    if (report.adminNotes != null && report.adminNotes!.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        'Admin Notes:',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.blue[50],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.blue[200]!),
                        ),
                        child: Text(report.adminNotes!),
                      ),
                    ],
                    SizedBox(height: isMobile ? 80 : 24),
                  ],
                ),
              ),
            ),

            // Actions
            if (report.status == 'pending' || report.status == 'reviewing')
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
                          FilledButton.icon(
                            onPressed: () {
                              Navigator.pop(context);
                              _showResolveDialog(context, ref, reportId);
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.green,
                              minimumSize: const Size.fromHeight(44),
                            ),
                            icon: const Icon(Icons.check),
                            label: const Text('Resolve Report'),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: () {
                              Navigator.pop(context);
                              _showDismissDialog(context, ref, reportId);
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red,
                              minimumSize: const Size.fromHeight(44),
                            ),
                            icon: const Icon(Icons.close),
                            label: const Text('Dismiss Report'),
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
                              _showDismissDialog(context, ref, reportId);
                            },
                            style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                            icon: const Icon(Icons.close, size: 18),
                            label: const Text('Dismiss'),
                          ),
                          const SizedBox(width: 8),
                          FilledButton.icon(
                            onPressed: () {
                              Navigator.pop(context);
                              _showResolveDialog(context, ref, reportId);
                            },
                            style: FilledButton.styleFrom(backgroundColor: Colors.green),
                            icon: const Icon(Icons.check, size: 18),
                            label: const Text('Resolve'),
                          ),
                        ],
                      ),
              ),
          ],
        );
  }

  void _showRemoveListingFromReport(BuildContext context, WidgetRef ref, Report report) async {
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove Listing'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Remove listing "${report.cropTitle}"?'),
            const SizedBox(height: 8),
            Text(
              'This will also resolve the report.',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Reason (required)',
                hintText: 'e.g., Violates policy, misleading information',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (reasonController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Reason is required'), backgroundColor: Colors.red),
                );
                return;
              }
              Navigator.pop(dialogContext, true);
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      try {
        final user = await ref.read(currentUserProvider.future);
        final adminId = user?.id;
        if (adminId == null) throw Exception('Not authenticated');

        final adminRepo = AdminRepository(
          SupabaseService.client,
          NotificationRepositoryImpl(),
        );

        await adminRepo.removeListing(
          listingId: report.cropId,
          adminId: adminId,
          reason: reasonController.text.trim(),
        );

        // Also resolve the report
        await ref.read(adminReportsProvider(status: 'pending').notifier).resolveReport(
              report.id,
              adminNotes: 'Listing removed: ${reasonController.text.trim()}',
            );

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Listing removed and report resolved'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: ${e.toString()}'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  void _showWarnFarmerFromReport(BuildContext context, WidgetRef ref, Report report) async {
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Warn Farmer'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Issue warning to the listing owner?'),
            const SizedBox(height: 8),
            Text(
              'This will also resolve the report.',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Warning reason (required)',
                hintText: 'e.g., Posted misleading product information',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (reasonController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Reason is required'), backgroundColor: Colors.red),
                );
                return;
              }
              Navigator.pop(dialogContext, true);
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('Warn'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      try {
        final user = await ref.read(currentUserProvider.future);
        final adminId = user?.id;
        if (adminId == null) throw Exception('Not authenticated');

        // Get farmer ID from crop
        final crop = await ref.read(cropRepositoryProvider).getCropById(report.cropId);
        if (crop == null) throw Exception('Listing not found');

        await ref.read(adminUserActionsProvider.notifier).warnUser(
              userId: crop.farmerId,
              reason: reasonController.text.trim(),
            );

        // Also resolve the report
        await ref.read(adminReportsProvider(status: 'pending').notifier).resolveReport(
              report.id,
              adminNotes: 'Farmer warned: ${reasonController.text.trim()}',
            );

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Farmer warned and report resolved'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: ${e.toString()}'), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  void _showResolveDialog(BuildContext context, WidgetRef ref, String reportId) {
    final notesController = TextEditingController();
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Resolve Report'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Add optional admin notes:'),
            const SizedBox(height: 12),
            TextField(
              controller: notesController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'e.g., Verified report, listing removed',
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
              Navigator.pop(dialogContext);
              try {
                await ref.read(adminReportsProvider(status: 'pending').notifier).resolveReport(
                      reportId,
                      adminNotes: notesController.text.isNotEmpty ? notesController.text : null,
                    );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Report resolved successfully'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: ${e.toString()}'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('Resolve'),
          ),
        ],
      ),
    );
  }

  void _showDismissDialog(BuildContext context, WidgetRef ref, String reportId) {
    final notesController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Dismiss Report'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Add reason for dismissal:'),
            const SizedBox(height: 12),
            TextField(
              controller: notesController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'e.g., False report, no violation found',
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
              Navigator.pop(dialogContext);
              try {
                await ref.read(adminReportsProvider(status: 'pending').notifier).dismissReport(
                      reportId,
                      adminNotes: notesController.text.isNotEmpty ? notesController.text : null,
                    );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Report dismissed'),
                      backgroundColor: Colors.orange,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: ${e.toString()}'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Dismiss'),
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
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}
