import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/report.dart';
import 'notification_repository_impl.dart';

class ReportsRepository {
  final SupabaseClient _client;
  final NotificationRepositoryImpl? _notificationRepo;

  ReportsRepository(this._client, [this._notificationRepo]);

  /// Get all reports with optional status filter
  Future<List<Report>> getAll({String? status}) async {
    try {
      final queryBuilder = _client
          .from('reports')
          .select('''
            *,
            reporter:profiles!reports_reporter_id_fkey(name),
            crop:crops(crop_name)
          ''');

      final query = (status != null && status != 'all')
          ? queryBuilder.eq('status', status).order('created_at', ascending: false)
          : queryBuilder.order('created_at', ascending: false);

      final response = await query;
      return (response as List)
          .map((json) => Report.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch reports: $e');
    }
  }

  /// Get a single report by ID
  Future<Report?> getById(String reportId) async {
    try {
      final response = await _client
          .from('reports')
          .select('''
            *,
            reporter:profiles!reporter_id(*),
            crop:crops(*)
          ''')
          .eq('id', reportId)
          .maybeSingle();

      if (response == null) return null;
      return Report.fromJson(response as Map<String, dynamic>);
    } catch (e) {
      throw Exception('Failed to fetch report: $e');
    }
  }

  /// Update report status (resolve or dismiss)
  Future<void> updateStatus(
    String reportId,
    String status,
    String adminId, {
    String? adminNotes,
  }) async {
    try {
      // Get report details before updating
      final reportResponse = await _client
          .from('reports')
          .select('reporter_id, crop_id, reason')
          .eq('id', reportId)
          .single();

      final reporterId = reportResponse['reporter_id'] as String;
      final cropId = reportResponse['crop_id'] as String;
      final reportReason = reportResponse['reason'] as String;

      await _client.from('reports').update({
        'status': status,
        'reviewed_by': adminId,
        'reviewed_at': DateTime.now().toIso8601String(),
        if (adminNotes != null) 'admin_notes': adminNotes,
      }).eq('id', reportId);

      // Log the admin action
      await _client.from('user_actions').insert({
        'user_id': reportId,
        'action_type': status == 'resolved' ? 'listing_removed' : 'report_dismissed',
        'reason': 'Report $status',
        'performed_by': adminId,
        'metadata': {'report_id': reportId},
      });

      // Send notification to reporter about outcome
      if (_notificationRepo != null) {
        try {
          final actionTaken = status == 'resolved'
              ? 'We removed the listing'
              : 'No action was taken';

          await _notificationRepo!.createReportOutcomeNotification(
            userId: reporterId,
            reportId: reportId,
            outcome: actionTaken,
          );
        } catch (e) {
          print('Warning: Failed to send report outcome notification: $e');
        }
      }
    } catch (e) {
      throw Exception('Failed to update report status: $e');
    }
  }

  /// Create a new report
  Future<Report> create({
    required String cropId,
    required String reporterId,
    required String reason,
    String? additionalDetails,
  }) async {
    try {
      final response = await _client
          .from('reports')
          .insert({
            'crop_id': cropId,
            'reporter_id': reporterId,
            'reason': reason,
            'additional_details': additionalDetails,
          })
          .select('''
            *,
            reporter:profiles!reporter_id(name, email),
            crop:crops(title)
          ''')
          .single();

      return Report.fromJson(response as Map<String, dynamic>);
    } catch (e) {
      throw Exception('Failed to create report: $e');
    }
  }

  /// Search reports by keyword
  Future<List<Report>> search(String query) async {
    try {
      final response = await _client
          .from('reports')
          .select('''
            *,
            reporter:profiles!reporter_id(name, email),
            crop:crops(title)
          ''')
          .or('crop.title.ilike.%$query%,reporter.name.ilike.%$query%')
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => Report.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Failed to search reports: $e');
    }
  }
}
