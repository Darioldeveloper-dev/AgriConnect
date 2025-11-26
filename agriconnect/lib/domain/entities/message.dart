/// Message entity - represents a chat message
/// Matches the 'messages' table in Supabase
class Message {
  final String id;
  final String conversationId;
  final String senderId;
  final String messageText;
  final bool isRead;
  final DateTime? deliveredAt;
  final DateTime? readAt;
  final DateTime createdAt;
  
  // Additional fields from joins
  final String? senderName;
  final String? senderAvatarUrl;

  const Message({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.messageText,
    required this.isRead,
    this.deliveredAt,
    this.readAt,
    required this.createdAt,
    this.senderName,
    this.senderAvatarUrl,
  });

  factory Message.fromJson(Map<String, dynamic> json) {
    return Message(
      id: json['id'] as String,
      conversationId: json['conversation_id'] as String,
      senderId: json['sender_id'] as String,
      messageText: json['message_text'] as String,
      isRead: json['is_read'] as bool,
      deliveredAt: json['delivered_at'] != null
          ? DateTime.parse(json['delivered_at'] as String)
          : null,
      readAt: json['read_at'] != null
          ? DateTime.parse(json['read_at'] as String)
          : null,
      createdAt: DateTime.parse(json['created_at'] as String),
      senderName: json['sender_name'] as String?,
      senderAvatarUrl: json['sender_avatar_url'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'conversation_id': conversationId,
      'sender_id': senderId,
      'message_text': messageText,
      'is_read': isRead,
      'delivered_at': deliveredAt?.toIso8601String(),
      'read_at': readAt?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }

  Message copyWith({
    String? id,
    String? conversationId,
    String? senderId,
    String? messageText,
    bool? isRead,
    DateTime? deliveredAt,
    DateTime? readAt,
    DateTime? createdAt,
    String? senderName,
    String? senderAvatarUrl,
  }) {
    return Message(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      senderId: senderId ?? this.senderId,
      messageText: messageText ?? this.messageText,
      isRead: isRead ?? this.isRead,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      readAt: readAt ?? this.readAt,
      createdAt: createdAt ?? this.createdAt,
      senderName: senderName ?? this.senderName,
      senderAvatarUrl: senderAvatarUrl ?? this.senderAvatarUrl,
    );
  }
}

/// Conversation entity - represents a chat thread
class Conversation {
  final String id;
  final String buyerId;
  final String farmerId;
  final String? cropId;
  final String? lastMessagePreview;
  final DateTime? lastMessageAt;
  final String? lastSenderId;
  final DateTime createdAt;
  
  // Additional fields from joins
  final String? otherUserName;
  final String? otherUserAvatar;
  final String? cropName;
  final int unreadCount;
  
  // Conversation management (user-specific)
  final bool isArchived;
  final bool isDeleted;

  const Conversation({
    required this.id,
    required this.buyerId,
    required this.farmerId,
    this.cropId,
    this.lastMessagePreview,
    this.lastMessageAt,
    this.lastSenderId,
    required this.createdAt,
    this.otherUserName,
    this.otherUserAvatar,
    this.cropName,
    this.unreadCount = 0,
    this.isArchived = false,
    this.isDeleted = false,
  });

  factory Conversation.fromJson(Map<String, dynamic> json) {
    return Conversation(
      id: json['id'] as String,
      buyerId: json['buyer_id'] as String,
      farmerId: json['farmer_id'] as String,
      cropId: json['crop_id'] as String?,
      lastMessagePreview: json['last_message_preview'] as String?,
      lastMessageAt: json['last_message_at'] != null
          ? DateTime.parse(json['last_message_at'] as String)
          : null,
      lastSenderId: json['last_sender_id'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      otherUserName: json['other_user_name'] as String?,
      otherUserAvatar: json['other_user_avatar'] as String?,
      cropName: json['crop_name'] as String?,
      unreadCount: json['unread_count'] as int? ?? 0,
      isArchived: json['is_archived'] as bool? ?? false,
      isDeleted: json['is_deleted'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'buyer_id': buyerId,
      'farmer_id': farmerId,
      'crop_id': cropId,
      'last_message_preview': lastMessagePreview,
      'last_message_at': lastMessageAt?.toIso8601String(),
      'last_sender_id': lastSenderId,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
