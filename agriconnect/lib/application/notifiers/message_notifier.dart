import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/message.dart';
import '../../domain/repositories/message_repository.dart';
import '../providers/app_providers.dart';

/// Message notifier provider
final messageNotifierProvider = Provider<MessageNotifier>((ref) {
  return MessageNotifier(ref);
});

/// Message notifier - handles messaging actions
class MessageNotifier {
  final Ref _ref;

  MessageNotifier(this._ref);

  MessageRepository get _messageRepo => _ref.read(messageRepositoryProvider);

  /// Send a message in a conversation
  Future<Message> sendMessage({
    required String conversationId,
    required String senderId,
    required String messageText,
  }) async {
    try {
      final message = await _messageRepo.sendMessage(
        conversationId: conversationId,
        senderId: senderId,
        messageText: messageText,
      );

      // Refresh conversations list
      _ref.invalidate(conversationsProvider);

      return message;
    } catch (e) {
      _ref.read(errorMessageProvider.notifier).state = e.toString();
      rethrow;
    }
  }

  /// Start a conversation with a farmer about a crop
  Future<Conversation> startConversation({
    required String buyerId,
    required String farmerId,
    String? cropId,
  }) async {
    try {
      final conversation = await _messageRepo.getOrCreateConversation(
        buyerId: buyerId,
        farmerId: farmerId,
        cropId: cropId,
      );

      // Refresh conversations list
      _ref.invalidate(conversationsProvider);

      return conversation;
    } catch (e) {
      _ref.read(errorMessageProvider.notifier).state = e.toString();
      rethrow;
    }
  }

  /// Mark messages in a conversation as read
  Future<void> markAsRead({
    required String conversationId,
    required String userId,
  }) async {
    try {
      await _messageRepo.markMessagesAsRead(
        conversationId: conversationId,
        userId: userId,
      );

      // Refresh unread count
      _ref.invalidate(unreadCountProvider);
      _ref.invalidate(conversationsProvider);
    } catch (e) {
      // Silent fail for mark as read
      print('Failed to mark as read: $e');
    }
  }

  /// Delete a conversation (hard delete)
  Future<void> deleteConversation(String conversationId) async {
    try {
      await _messageRepo.deleteConversation(conversationId);

      // Refresh conversations list
      _ref.invalidate(conversationsProvider);
      _ref.invalidate(conversationsStreamProvider);
      _ref.invalidate(unreadCountProvider);
    } catch (e) {
      _ref.read(errorMessageProvider.notifier).state = e.toString();
      rethrow;
    }
  }

  /// Archive or unarchive a conversation (hides from main list)
  Future<void> archiveConversation({
    required String conversationId,
    required String userId,
    required bool isArchived,
  }) async {
    try {
      await _messageRepo.archiveConversation(
        conversationId: conversationId,
        userId: userId,
        isArchived: isArchived,
      );

      // Refresh conversations list
      _ref.invalidate(conversationsProvider);
      _ref.invalidate(conversationsStreamProvider);
    } catch (e) {
      _ref.read(errorMessageProvider.notifier).state = e.toString();
      rethrow;
    }
  }

  /// Delete conversation for me only (other person keeps it)
  Future<void> deleteConversationForMe({
    required String conversationId,
    required String userId,
  }) async {
    try {
      await _messageRepo.softDeleteConversation(
        conversationId: conversationId,
        userId: userId,
      );

      // Refresh conversations list
      _ref.invalidate(conversationsProvider);
      _ref.invalidate(conversationsStreamProvider);
    } catch (e) {
      _ref.read(errorMessageProvider.notifier).state = e.toString();
      rethrow;
    }
  }

  /// Block a user (prevents them from messaging)
  Future<void> blockUser({
    required String blockerId,
    required String blockedId,
    String? reason,
  }) async {
    try {
      await _messageRepo.blockUser(
        blockerId: blockerId,
        blockedId: blockedId,
        reason: reason,
      );

      // Refresh conversations list (blocked conversations will be filtered out)
      _ref.invalidate(conversationsProvider);
      _ref.invalidate(conversationsStreamProvider);
    } catch (e) {
      _ref.read(errorMessageProvider.notifier).state = e.toString();
      rethrow;
    }
  }

  /// Unblock a user
  Future<void> unblockUser({
    required String blockerId,
    required String blockedId,
  }) async {
    try {
      await _messageRepo.unblockUser(
        blockerId: blockerId,
        blockedId: blockedId,
      );

      // Refresh conversations list
      _ref.invalidate(conversationsProvider);
      _ref.invalidate(conversationsStreamProvider);
    } catch (e) {
      _ref.read(errorMessageProvider.notifier).state = e.toString();
      rethrow;
    }
  }

  /// Check if a user is blocked
  Future<bool> isUserBlocked({
    required String blockerId,
    required String blockedId,
  }) async {
    try {
      return await _messageRepo.isUserBlocked(
        blockerId: blockerId,
        blockedId: blockedId,
      );
    } catch (e) {
      return false;
    }
  }
}
