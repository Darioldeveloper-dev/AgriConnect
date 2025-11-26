import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/report.dart';
import '../../infrastructure/repositories/reports_repository.dart';
import '../../infrastructure/repositories/notification_repository_impl.dart';
import 'app_providers.dart';

part 'admin_reports_provider.g.dart';

/// Provider for the reports repository
@riverpod
ReportsRepository reportsRepository(ReportsRepositoryRef ref) {
  final notificationRepo = ref.read(notificationRepositoryProvider) as NotificationRepositoryImpl;
  return ReportsRepository(Supabase.instance.client, notificationRepo);
}

/// Provider for fetching reports with optional status filter
@riverpod
class AdminReports extends _$AdminReports {
  @override
  Future<List<Report>> build({String status = 'all'}) async {
    final repo = ref.read(reportsRepositoryProvider);
    return await repo.getAll(status: status);
  }

  /// Resolve a report
  Future<void> resolveReport(String reportId, {String? adminNotes}) async {
    final repo = ref.read(reportsRepositoryProvider);
    final user = await ref.read(currentUserProvider.future);
    final adminId = user?.id;

    if (adminId == null) {
      throw Exception('Not authenticated');
    }

    await repo.updateStatus(reportId, 'resolved', adminId, adminNotes: adminNotes);
    ref.invalidateSelf();
  }

  /// Dismiss a report
  Future<void> dismissReport(String reportId, {String? adminNotes}) async {
    final repo = ref.read(reportsRepositoryProvider);
    final user = await ref.read(currentUserProvider.future);
    final adminId = user?.id;

    if (adminId == null) {
      throw Exception('Not authenticated');
    }

    await repo.updateStatus(reportId, 'rejected', adminId, adminNotes: adminNotes);
    ref.invalidateSelf();
  }

  /// Refresh the reports list
  Future<void> refresh() async {
    ref.invalidateSelf();
  }
}

/// Provider for a single report
@riverpod
Future<Report?> reportDetail(ReportDetailRef ref, String reportId) async {
  final repo = ref.read(reportsRepositoryProvider);
  return await repo.getById(reportId);
}

/// Provider for searching reports
@riverpod
Future<List<Report>> searchReports(SearchReportsRef ref, String query) async {
  final repo = ref.read(reportsRepositoryProvider);
  if (query.isEmpty) {
    return await repo.getAll();
  }
  return await repo.search(query);
}
