import '../entities/message.dart';

/// Message repository interface
/// Defines the contract for messaging operations
abstract class MessageRepository {
  /// Get all conversations for a user
  Future<List<Conversation>> getConversations(String userId);
  
  /// Get single conversation by ID
  Future<Conversation> getConversationById(String conversationId);
  
  /// Get or create a conversation between buyer and farmer about a crop
  Future<Conversation> getOrCreateConversation({
    required String buyerId,
    required String farmerId,
    String? cropId,
  });
  
  /// Get messages for a conversation
  Future<List<Message>> getMessages(String conversationId);
  
  /// Send a message
  Future<Message> sendMessage({
    required String conversationId,
    required String senderId,
    required String messageText,
  });
  
  /// Mark messages as read
  Future<void> markMessagesAsRead({
    required String conversationId,
    required String userId,
  });
  
  /// Get unread message count for user
  Future<int> getUnreadCount(String userId);
  
  /// Stream of new messages for a conversation (real-time)
  Stream<Message> subscribeToMessages(String conversationId);
  
  /// Stream of conversation updates (real-time)
  Stream<List<Conversation>> subscribeToConversations(String userId);
  
  /// Delete a conversation (hard delete)
  Future<void> deleteConversation(String conversationId);
  
  /// Archive/unarchive a conversation for a user
  Future<void> archiveConversation({
    required String conversationId,
    required String userId,
    required bool isArchived,
  });
  
  /// Soft delete a conversation for a user (other person keeps it)
  Future<void> softDeleteConversation({
    required String conversationId,
    required String userId,
  });
  
  /// Block a user (prevents them from messaging)
  Future<void> blockUser({
    required String blockerId,
    required String blockedId,
    String? reason,
  });
  
  /// Unblock a user
  Future<void> unblockUser({
    required String blockerId,
    required String blockedId,
  });
  
  /// Check if a user is blocked
  Future<bool> isUserBlocked({
    required String blockerId,
    required String blockedId,
  });
  
  /// Get list of blocked user IDs
  Future<List<String>> getBlockedUserIds(String userId);
  
  /// Get archived conversations for a user
  Future<List<Conversation>> getArchivedConversations(String userId);
  
  /// Set typing indicator for current user
  /// isTyping: true to show user is typing, false to hide
  Future<void> setTyping(String conversationId, String userId, bool isTyping);
  
  /// Subscribe to typing indicators for a conversation
  /// Returns stream of user IDs who are currently typing (excluding current user)
  Stream<List<String>> subscribeToTypingIndicators(String conversationId, String currentUserId);
}
