import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/models/report.dart';

class ReportRepository {
  final SupabaseClient _supabase;

  ReportRepository(this._supabase);

  /// Submit a new report
  Future<void> submitReport({
    required String cropId,
    required String reporterId,
    required ReportReason reason,
    String? details,
  }) async {
    await _supabase.from('reports').insert({
      'crop_id': cropId,
      'reporter_id': reporterId,
      'reason': reason.name,
      'details': details,
      'status': ReportStatus.pending.name,
    });
  }

  /// Get all reports with filters
  Future<List<Report>> getReports({
    ReportStatus? status,
    String? searchQuery,
    int limit = 50,
    int offset = 0,
  }) async {
    var query = _supabase
        .from('reports')
        .select('''
          *,
          reporter:profiles!reporter_id(name, email),
          crop:crops!crop_id(crop_name, farmer:profiles!farmer_id(name))
        ''')
        .order('created_at', ascending: false)
        .range(offset, offset + limit - 1);

    if (status != null) {
      query = query.eq('status', status.name);
    }

    final response = await query;
    return (response as List)
        .map((json) => Report.fromJson({
              ...json,
              'reporterName': json['reporter']?['name'],
              'reporterEmail': json['reporter']?['email'],
              'cropName': json['crop']?['crop_name'],
              'farmerName': json['crop']?['farmer']?['name'],
            }))
        .toList();
  }

  /// Get a single report by ID
  Future<Report?> getReportById(String reportId) async {
    final response = await _supabase
        .from('reports')
        .select('''
          *,
          reporter:profiles!reporter_id(name, email),
          crop:crops!crop_id(crop_name, farmer:profiles!farmer_id(name))
        ''')
        .eq('id', reportId)
        .single();

    return Report.fromJson({
      ...response,
      'reporterName': response['reporter']?['name'],
      'reporterEmail': response['reporter']?['email'],
      'cropName': response['crop']?['crop_name'],
      'farmerName': response['crop']?['farmer']?['name'],
    });
  }

  /// Update report status
  Future<void> updateReportStatus({
    required String reportId,
    required ReportStatus status,
    String? adminNotes,
    required String adminId,
  }) async {
    final data = {
      'status': status.name,
      'resolved_by': adminId,
    };

    if (adminNotes != null) {
      data['admin_notes'] = adminNotes;
    }

    if (status == ReportStatus.resolved || status == ReportStatus.dismissed) {
      data['resolved_at'] = DateTime.now().toIso8601String();
    }

    await _supabase.from('reports').update(data).eq('id', reportId);
  }

  /// Get report count by status
  Future<Map<ReportStatus, int>> getReportCounts() async {
    final response = await _supabase
        .from('reports')
        .select('status')
        .count(CountOption.exact);

    // Group by status
    final counts = <ReportStatus, int>{};
    for (var status in ReportStatus.values) {
      final count = await _supabase
          .from('reports')
          .select('id', const FetchOptions(count: CountOption.exact))
          .eq('status', status.name)
          .count();
      counts[status] = count;
    }

    return counts;
  }

  /// Stream reports for real-time updates
  Stream<List<Report>> streamReports({ReportStatus? status}) {
    var query = _supabase
        .from('reports')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false);

    return query.map((data) => data
        .map((json) => Report.fromJson(json as Map<String, dynamic>))
        .toList());
  }
}
