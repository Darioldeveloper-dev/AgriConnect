/// Report entity - represents a user-submitted report on a listing
class Report {
  final String id;
  final String cropId;
  final String reporterId;
  final String reporterName;
  final String reporterEmail;
  final String cropTitle;
  final String reason;
  final String? additionalDetails;
  final String status; // 'pending', 'reviewing', 'resolved', 'rejected'
  final String? adminNotes;
  final String? reviewedBy;
  final DateTime createdAt;
  final DateTime? reviewedAt;
  final DateTime updatedAt;

  const Report({
    required this.id,
    required this.cropId,
    required this.reporterId,
    required this.reporterName,
    required this.reporterEmail,
    required this.cropTitle,
    required this.reason,
    this.additionalDetails,
    required this.status,
    this.adminNotes,
    this.reviewedBy,
    required this.createdAt,
    this.reviewedAt,
    required this.updatedAt,
  });

  factory Report.fromJson(Map<String, dynamic> json) {
    return Report(
      id: json['id'] as String,
      cropId: json['crop_id'] as String,
      reporterId: json['reporter_id'] as String,
      reporterName: (json['reporter'] as Map<String, dynamic>?)?['name'] as String? ?? 'Unknown',
      reporterEmail: (json['reporter'] as Map<String, dynamic>?)?['email'] as String? ?? '',
      cropTitle: (json['crop'] as Map<String, dynamic>?)?['title'] as String? ?? 'Unknown Listing',
      reason: json['reason'] as String,
      additionalDetails: json['additional_details'] as String?,
      status: json['status'] as String,
      adminNotes: json['admin_notes'] as String?,
      reviewedBy: json['reviewed_by'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      reviewedAt: json['reviewed_at'] != null 
          ? DateTime.parse(json['reviewed_at'] as String)
          : null,
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'crop_id': cropId,
      'reporter_id': reporterId,
      'reason': reason,
      'additional_details': additionalDetails,
      'status': status,
      'admin_notes': adminNotes,
      'reviewed_by': reviewedBy,
      'created_at': createdAt.toIso8601String(),
      'reviewed_at': reviewedAt?.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Report copyWith({
    String? id,
    String? cropId,
    String? reporterId,
    String? reporterName,
    String? reporterEmail,
    String? cropTitle,
    String? reason,
    String? additionalDetails,
    String? status,
    String? adminNotes,
    String? reviewedBy,
    DateTime? createdAt,
    DateTime? reviewedAt,
    DateTime? updatedAt,
  }) {
    return Report(
      id: id ?? this.id,
      cropId: cropId ?? this.cropId,
      reporterId: reporterId ?? this.reporterId,
      reporterName: reporterName ?? this.reporterName,
      reporterEmail: reporterEmail ?? this.reporterEmail,
      cropTitle: cropTitle ?? this.cropTitle,
      reason: reason ?? this.reason,
      additionalDetails: additionalDetails ?? this.additionalDetails,
      status: status ?? this.status,
      adminNotes: adminNotes ?? this.adminNotes,
      reviewedBy: reviewedBy ?? this.reviewedBy,
      createdAt: createdAt ?? this.createdAt,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
