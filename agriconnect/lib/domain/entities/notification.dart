/// Notification type enum
/// Represents different types of notifications in the system
enum NotificationType {
  message('message'),
  view('view'),
  save('save'),
  inquiry('inquiry'),
  expiryWarning('expiry_warning'),
  expired('expired'),
  sold('sold'),
  adminWarning('admin_warning'),
  adminSuspension('admin_suspension'),
  adminBan('admin_ban'),
  adminListingRemoved('admin_listing_removed'),
  reportOutcome('report_outcome'),
  system('system');

  final String value;
  const NotificationType(this.value);

  /// Create NotificationType from string
  static NotificationType fromString(String value) {
    return NotificationType.values.firstWhere(
      (type) => type.value == value,
      orElse: () => NotificationType.system,
    );
  }

  /// Get display name for UI
  String get displayName {
    switch (this) {
      case NotificationType.message:
        return 'New Message';
      case NotificationType.view:
        return 'Listing Viewed';
      case NotificationType.save:
        return 'Listing Saved';
      case NotificationType.inquiry:
        return 'New Inquiry';
      case NotificationType.expiryWarning:
        return 'Expiring Soon';
      case NotificationType.expired:
        return 'Listing Expired';
      case NotificationType.sold:
        return 'Item Sold';
      case NotificationType.adminWarning:
        return 'Warning';
      case NotificationType.adminSuspension:
        return 'Account Suspended';
      case NotificationType.adminBan:
        return 'Account Banned';
      case NotificationType.adminListingRemoved:
        return 'Listing Removed';
      case NotificationType.reportOutcome:
        return 'Report Update';
      case NotificationType.system:
        return 'System Notice';
    }
  }

  /// Get icon for notification type
  String get iconName {
    switch (this) {
      case NotificationType.message:
        return 'message';
      case NotificationType.view:
        return 'visibility';
      case NotificationType.save:
        return 'bookmark';
      case NotificationType.inquiry:
        return 'chat_bubble';
      case NotificationType.expiryWarning:
        return 'schedule';
      case NotificationType.expired:
        return 'event_busy';
      case NotificationType.sold:
        return 'check_circle';
      case NotificationType.adminWarning:
        return 'warning';
      case NotificationType.adminSuspension:
        return 'block';
      case NotificationType.adminBan:
        return 'cancel';
      case NotificationType.adminListingRemoved:
        return 'delete';
      case NotificationType.reportOutcome:
        return 'flag';
      case NotificationType.system:
        return 'info';
    }
  }

  /// Get color category for notification type
  String get colorCategory {
    switch (this) {
      case NotificationType.message:
      case NotificationType.inquiry:
        return 'blue';
      case NotificationType.view:
      case NotificationType.save:
      case NotificationType.sold:
        return 'green';
      case NotificationType.expiryWarning:
      case NotificationType.adminWarning:
        return 'orange';
      case NotificationType.expired:
      case NotificationType.adminSuspension:
      case NotificationType.adminBan:
      case NotificationType.adminListingRemoved:
        return 'red';
      case NotificationType.reportOutcome:
        return 'purple';
      case NotificationType.system:
        return 'grey';
    }
  }

  /// Check if notification is critical (non-dismissible)
  bool get isCritical {
    return this == NotificationType.adminBan ||
        this == NotificationType.adminSuspension ||
        this == NotificationType.adminListingRemoved;
  }
}

/// Notification entity
/// Represents a user notification in the system
/// Matches the 'notifications' table in Supabase
class Notification {
  final String id;
  final String userId;
  final NotificationType type;
  final String title;
  final String body;
  final Map<String, dynamic>? data;
  final String? actionUrl;
  final bool isRead;
  final DateTime createdAt;
  final DateTime? readAt;
  final DateTime? expiresAt;

  const Notification({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    required this.body,
    this.data,
    this.actionUrl,
    required this.isRead,
    required this.createdAt,
    this.readAt,
    this.expiresAt,
  });

  /// Create Notification from Supabase JSON
  factory Notification.fromJson(Map<String, dynamic> json) {
    return Notification(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      type: NotificationType.fromString(json['notification_type'] as String),
      title: json['title'] as String,
      body: json['body'] as String,
      data: json['data'] as Map<String, dynamic>?,
      actionUrl: json['action_url'] as String?,
      isRead: json['is_read'] as bool,
      createdAt: DateTime.parse(json['created_at'] as String),
      readAt: json['read_at'] != null 
          ? DateTime.parse(json['read_at'] as String) 
          : null,
      expiresAt: json['expires_at'] != null
          ? DateTime.parse(json['expires_at'] as String)
          : null,
    );
  }

  /// Convert Notification to JSON for Supabase
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'notification_type': type.value,
      'title': title,
      'body': body,
      'data': data,
      'action_url': actionUrl,
      'is_read': isRead,
      'created_at': createdAt.toIso8601String(),
      'read_at': readAt?.toIso8601String(),
      'expires_at': expiresAt?.toIso8601String(),
    };
  }

  /// Copy with method for immutability
  Notification copyWith({
    String? id,
    String? userId,
    NotificationType? type,
    String? title,
    String? body,
    Map<String, dynamic>? data,
    String? actionUrl,
    bool? isRead,
    DateTime? createdAt,
    DateTime? readAt,
    DateTime? expiresAt,
  }) {
    return Notification(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      data: data ?? this.data,
      actionUrl: actionUrl ?? this.actionUrl,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
      readAt: readAt ?? this.readAt,
      expiresAt: expiresAt ?? this.expiresAt,
    );
  }

  /// Check if notification has expired
  bool get isExpired {
    if (expiresAt == null) return false;
    return DateTime.now().isAfter(expiresAt!);
  }

  /// Get time ago string for display
  String get timeAgo {
    final duration = DateTime.now().difference(createdAt);
    
    if (duration.inMinutes < 1) {
      return 'Just now';
    } else if (duration.inMinutes < 60) {
      return '${duration.inMinutes}m ago';
    } else if (duration.inHours < 24) {
      return '${duration.inHours}h ago';
    } else if (duration.inDays < 7) {
      return '${duration.inDays}d ago';
    } else {
      return '${(duration.inDays / 7).floor()}w ago';
    }
  }

  /// Get data field helper methods
  String? get cropId => data?['crop_id'] as String?;
  String? get conversationId => data?['conversation_id'] as String?;
  String? get messageId => data?['message_id'] as String?;
  String? get reportId => data?['report_id'] as String?;
  String? get senderId => data?['sender_id'] as String?;
  String? get senderName => data?['sender_name'] as String?;
  int? get viewCount => data?['view_count'] as int?;
  int? get messageCount => data?['message_count'] as int?;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Notification && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'Notification(id: $id, type: ${type.value}, title: $title, isRead: $isRead)';
  }
}
