/// User action entity - represents an admin action taken on a user
class UserAction {
  final String id;
  final String userId;
  final String actionType; // 'warned', 'suspended', 'banned', 'unbanned', 'listing_removed', 'listing_featured', 'account_deleted'
  final String reason;
  final String performedBy;
  final DateTime? expiresAt;
  final Map<String, dynamic> metadata;
  final DateTime createdAt;

  const UserAction({
    required this.id,
    required this.userId,
    required this.actionType,
    required this.reason,
    required this.performedBy,
    this.expiresAt,
    this.metadata = const {},
    required this.createdAt,
  });

  factory UserAction.fromJson(Map<String, dynamic> json) {
    return UserAction(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      actionType: json['action_type'] as String,
      reason: json['reason'] as String,
      performedBy: json['performed_by'] as String,
      expiresAt: json['expires_at'] != null
          ? DateTime.parse(json['expires_at'] as String)
          : null,
      metadata: (json['metadata'] as Map<String, dynamic>?) ?? {},
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'action_type': actionType,
      'reason': reason,
      'performed_by': performedBy,
      'expires_at': expiresAt?.toIso8601String(),
      'metadata': metadata,
      'created_at': createdAt.toIso8601String(),
    };
  }

  bool get isActive {
    if (expiresAt == null) return true;
    return DateTime.now().isBefore(expiresAt!);
  }

  bool get isSuspension => actionType == 'suspended';
  bool get isBan => actionType == 'banned';
  bool get isUnban => actionType == 'unbanned';

  UserAction copyWith({
    String? id,
    String? userId,
    String? actionType,
    String? reason,
    String? performedBy,
    DateTime? expiresAt,
    Map<String, dynamic>? metadata,
    DateTime? createdAt,
  }) {
    return UserAction(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      actionType: actionType ?? this.actionType,
      reason: reason ?? this.reason,
      performedBy: performedBy ?? this.performedBy,
      expiresAt: expiresAt ?? this.expiresAt,
      metadata: metadata ?? this.metadata,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
