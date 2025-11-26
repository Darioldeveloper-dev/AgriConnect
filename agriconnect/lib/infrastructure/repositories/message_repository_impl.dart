import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../domain/entities/message.dart';
import '../../domain/repositories/message_repository.dart';
import '../services/supabase_service.dart';
import 'notification_repository_impl.dart';

class MessageRepositoryImpl implements MessageRepository {
  final SupabaseClient _supabase = SupabaseService.client;
  static const uuid = Uuid();

  @override
  Future<List<Conversation>> getConversations(String userId) async {
    final response = await _supabase
        .from('conversations')
        .select('''
          *,
          crops(crop_name),
          buyer:buyer_id(name, avatar_url),
          farmer:farmer_id(name, avatar_url)
        ''')
        .or('buyer_id.eq.$userId,farmer_id.eq.$userId')
        .order('last_message_at', ascending: false);

    // Get blocked users to filter them out
    final blockedIds = await getBlockedUserIds(userId);

    return (response as List).map((json) {
      // Determine who is the "other user"
      final isBuyer = json['buyer_id'] == userId;
      final otherUser = isBuyer ? json['farmer'] : json['buyer'];
      final otherUserId = isBuyer ? json['farmer_id'] : json['buyer_id'];
      
      // Check if archived or deleted for this user
      final isArchived = isBuyer 
          ? (json['is_archived_by_buyer'] ?? false)
          : (json['is_archived_by_farmer'] ?? false);
      final isDeleted = isBuyer
          ? (json['deleted_by_buyer'] ?? false)
          : (json['deleted_by_farmer'] ?? false);

      return Conversation.fromJson({
        ...json,
        'other_user_name': otherUser?['name'],
        'other_user_avatar': otherUser?['avatar_url'],
        'crop_name': json['crops']?['crop_name'],
        'is_archived': isArchived,
        'is_deleted': isDeleted,
      });
    }).where((conv) {
      // Filter out deleted conversations and blocked users
      final otherUserId = conv.buyerId == userId ? conv.farmerId : conv.buyerId;
      return !conv.isDeleted && !blockedIds.contains(otherUserId);
    }).toList();
  }

  @override
  Future<Conversation> getConversationById(String conversationId) async {
    final response = await _supabase
        .from('conversations')
        .select('''
          *,
          crops(crop_name, crop_id:id),
          buyer:buyer_id(name, avatar_url),
          farmer:farmer_id(name, avatar_url)
        ''')
        .eq('id', conversationId)
        .single();

    // Get current user to determine who is "other user"
    final currentUserId = _supabase.auth.currentUser?.id;
    final isBuyer = response['buyer_id'] == currentUserId;
    final otherUser = isBuyer ? response['farmer'] : response['buyer'];

    return Conversation.fromJson({
      ...response,
      'other_user_name': otherUser?['name'],
      'other_user_avatar': otherUser?['avatar_url'],
      'crop_name': response['crops']?['crop_name'],
      'crop_id': response['crops']?['crop_id'],
    });
  }

  @override
  Future<Conversation> getOrCreateConversation({
    required String buyerId,
    required String farmerId,
    String? cropId,
  }) async {
    // Try to find existing conversation
    final existing = await _supabase
        .from('conversations')
        .select()
        .eq('buyer_id', buyerId)
        .eq('farmer_id', farmerId)
        .maybeSingle();

    if (existing != null) {
      // Unarchive and undelete for both users when reopening conversation
      // This handles the case when user clicks on a product they previously archived
      await _supabase.from('conversations').update({
        'is_archived_by_buyer': false,
        'is_archived_by_farmer': false,
        'deleted_by_buyer': false,
        'deleted_by_farmer': false,
      }).eq('id', existing['id']);
      
      // Fetch updated conversation
      final updated = await _supabase
          .from('conversations')
          .select()
          .eq('id', existing['id'])
          .single();
      
      return Conversation.fromJson(updated);
    }

    // Create new conversation
    final newConversation = await _supabase
        .from('conversations')
        .insert({
          'buyer_id': buyerId,
          'farmer_id': farmerId,
          'crop_id': cropId,
        })
        .select()
        .single();
    
    // Create inquiry notification for farmer
    if (cropId != null) {
      try {
        final buyerProfile = await _supabase
            .from('profiles')
            .select('name')
            .eq('id', buyerId)
            .single();
        
        final crop = await _supabase
            .from('crops')
            .select('crop_name')
            .eq('id', cropId)
            .single();
        
        final notificationRepo = NotificationRepositoryImpl();
        await notificationRepo.createInquiryNotification(
          farmerId: farmerId,
          buyerName: buyerProfile['name'] ?? 'Someone',
          buyerId: buyerId,
          cropName: crop['crop_name'] ?? 'a listing',
          cropId: cropId,
          conversationId: newConversation['id'],
        );
      } catch (e) {
        // Don't fail conversation creation if notification fails
        print('Failed to create inquiry notification: $e');
      }
    }

    return Conversation.fromJson(newConversation);
  }

  @override
  Future<List<Message>> getMessages(String conversationId) async {
    final response = await _supabase
        .from('messages')
        .select('''
          *,
          sender:sender_id(name, avatar_url)
        ''')
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true);

    return (response as List).map((json) {
      return Message.fromJson({
        ...json,
        'sender_name': json['sender']?['name'],
        'sender_avatar_url': json['sender']?['avatar_url'],
      });
    }).toList();
  }

  @override
  Future<Message> sendMessage({
    required String conversationId,
    required String senderId,
    required String messageText,
  }) async {
    // Insert message
    final messageResponse = await _supabase
        .from('messages')
        .insert({
          'conversation_id': conversationId,
          'sender_id': senderId,
          'message_text': messageText,
        })
        .select()
        .single();

    // Update conversation's last_message info AND unarchive for both users
    // Following WhatsApp/Messenger behavior: new message unarchives conversation
    await _supabase.from('conversations').update({
      'last_message_preview': messageText.length > 100
          ? '${messageText.substring(0, 100)}...'
          : messageText,
      'last_message_at': DateTime.now().toIso8601String(),
      'last_sender_id': senderId,
      'is_archived_by_buyer': false,  // Unarchive for buyer
      'is_archived_by_farmer': false, // Unarchive for farmer
    }).eq('id', conversationId);

    // Create notification for recipient
    try {
      final conversation = await getConversationById(conversationId);
      final recipientId = conversation.buyerId == senderId 
          ? conversation.farmerId 
          : conversation.buyerId;
      
      // Get sender info
      final senderProfile = await _supabase
          .from('profiles')
          .select('name')
          .eq('id', senderId)
          .single();
      
      final notificationRepo = NotificationRepositoryImpl();
      await notificationRepo.createMessageNotification(
        recipientUserId: recipientId,
        senderName: senderProfile['name'] ?? 'Someone',
        senderId: senderId,
        conversationId: conversationId,
        messageId: messageResponse['id'],
        messageBody: messageText,
      );
    } catch (e) {
      // Don't fail message send if notification fails
      print('Failed to create message notification: $e');
    }

    return Message.fromJson(messageResponse);
  }

  @override
  Future<void> markMessagesAsRead({
    required String conversationId,
    required String userId,
  }) async {
    // Mark all unread messages in this conversation as read
    // (messages not sent by this user)
    await _supabase
        .from('messages')
        .update({'is_read': true})
        .eq('conversation_id', conversationId)
        .neq('sender_id', userId)
        .eq('is_read', false);
  }

  @override
  Future<int> getUnreadCount(String userId) async {
    // Get all conversations where user is participant
    final conversations = await _supabase
        .from('conversations')
        .select('id')
        .or('buyer_id.eq.$userId,farmer_id.eq.$userId');

    if (conversations.isEmpty) return 0;

    final conversationIds =
        (conversations as List).map((c) => c['id'] as String).toList();

    // Count unread messages in those conversations (not sent by this user)
    final result = await _supabase
        .from('messages')
        .select()
        .inFilter('conversation_id', conversationIds)
        .neq('sender_id', userId)
        .eq('is_read', false)
        .count();

    return result.count;
  }

  @override
  Stream<Message> subscribeToMessages(String conversationId) {
    return _supabase
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', conversationId)
        .order('created_at')
        .asyncMap((data) async {
          if (data.isEmpty) return null;
          
          final latestMessage = data.last;
          
          // Fetch sender info
          final sender = await _supabase
              .from('profiles')
              .select('name, avatar_url')
              .eq('id', latestMessage['sender_id'])
              .single();

          return Message.fromJson({
            ...latestMessage,
            'sender_name': sender['name'],
            'sender_avatar_url': sender['avatar_url'],
          });
        })
        .where((message) => message != null)
        .cast<Message>();
  }

  @override
  Stream<List<Conversation>> subscribeToConversations(String userId) async* {
    // Get blocked users list once
    final blockedIds = await getBlockedUserIds(userId);
    
    yield* _supabase
        .from('conversations')
        .stream(primaryKey: ['id'])
        .order('last_message_at', ascending: false)
        .asyncMap((data) async {
          final conversations = <Conversation>[];

          for (final json in data) {
            // Only include conversations where user is a participant
            if (json['buyer_id'] != userId && json['farmer_id'] != userId) {
              continue;
            }

            // Fetch related data
            final isBuyer = json['buyer_id'] == userId;
            final otherUserId =
                isBuyer ? json['farmer_id'] : json['buyer_id'];

            // Skip blocked users
            if (blockedIds.contains(otherUserId)) {
              continue;
            }

            // Check if archived or deleted for this user
            final isArchived = isBuyer 
                ? (json['is_archived_by_buyer'] ?? false)
                : (json['is_archived_by_farmer'] ?? false);
            final isDeleted = isBuyer
                ? (json['deleted_by_buyer'] ?? false)
                : (json['deleted_by_farmer'] ?? false);

            // Skip archived and deleted conversations
            if (isArchived || isDeleted) {
              continue;
            }

            final otherUser = await _supabase
                .from('profiles')
                .select('name, avatar_url')
                .eq('id', otherUserId)
                .single();

            String? cropName;
            if (json['crop_id'] != null) {
              final crop = await _supabase
                  .from('crops')
                  .select('crop_name')
                  .eq('id', json['crop_id'])
                  .maybeSingle();
              cropName = crop?['crop_name'];
            }

            // Get unread count for this conversation
            final unreadResult = await _supabase
                .from('messages')
                .select()
                .eq('conversation_id', json['id'])
                .neq('sender_id', userId)
                .eq('is_read', false)
                .count();

            conversations.add(Conversation.fromJson({
              ...json,
              'other_user_name': otherUser['name'],
              'other_user_avatar': otherUser['avatar_url'],
              'crop_name': cropName,
              'unread_count': unreadResult.count ?? 0,
              'is_archived': isArchived,
              'is_deleted': isDeleted,
            }));
          }

          return conversations;
        });
  }

  @override
  Future<void> deleteConversation(String conversationId) async {
    // Delete all messages first (cascade should handle this, but being explicit)
    await _supabase.from('messages').delete().eq('conversation_id', conversationId);
    
    // Delete the conversation
    await _supabase.from('conversations').delete().eq('id', conversationId);
  }

  /// Archive conversation (silent - other person sees nothing)
  /// Follows WhatsApp/Messenger pattern - just hides from main list
  Future<void> archiveConversation({
    required String conversationId,
    required String userId,
    required bool isArchived,
  }) async {
    // Get conversation to determine if user is buyer or farmer
    final conv = await _supabase
        .from('conversations')
        .select('buyer_id, farmer_id')
        .eq('id', conversationId)
        .single();

    final isBuyer = conv['buyer_id'] == userId;
    final columnName = isBuyer ? 'is_archived_by_buyer' : 'is_archived_by_farmer';

    await _supabase
        .from('conversations')
        .update({columnName: isArchived})
        .eq('id', conversationId);
  }

  /// Delete conversation for current user only (silent - other person keeps it)
  /// Follows "Delete for Me" pattern from WhatsApp
  Future<void> softDeleteConversation({
    required String conversationId,
    required String userId,
  }) async {
    // Get conversation to determine if user is buyer or farmer
    final conv = await _supabase
        .from('conversations')
        .select('buyer_id, farmer_id')
        .eq('id', conversationId)
        .single();

    final isBuyer = conv['buyer_id'] == userId;
    final columnName = isBuyer ? 'deleted_by_buyer' : 'deleted_by_farmer';

    await _supabase
        .from('conversations')
        .update({columnName: true})
        .eq('id', conversationId);
  }

  /// Block user (silent - blocked person gets no notification)
  /// Blocked users cannot send messages
  Future<void> blockUser({
    required String blockerId,
    required String blockedId,
    String? reason,
  }) async {
    await _supabase.from('blocked_users').insert({
      'blocker_id': blockerId,
      'blocked_id': blockedId,
      'reason': reason,
    });
  }

  /// Unblock user
  Future<void> unblockUser({
    required String blockerId,
    required String blockedId,
  }) async {
    await _supabase
        .from('blocked_users')
        .delete()
        .eq('blocker_id', blockerId)
        .eq('blocked_id', blockedId);
  }

  /// Check if user is blocked
  Future<bool> isUserBlocked({
    required String blockerId,
    required String blockedId,
  }) async {
    final result = await _supabase
        .from('blocked_users')
        .select()
        .eq('blocker_id', blockerId)
        .eq('blocked_id', blockedId)
        .maybeSingle();

    return result != null;
  }

  /// Get list of blocked users
  Future<List<String>> getBlockedUserIds(String userId) async {
    final result = await _supabase
        .from('blocked_users')
        .select('blocked_id')
        .eq('blocker_id', userId);

    return (result as List).map((r) => r['blocked_id'] as String).toList();
  }

  /// Get archived conversations (hidden from main list but not deleted)
  Future<List<Conversation>> getArchivedConversations(String userId) async {
    final response = await _supabase
        .from('conversations')
        .select('''
          *,
          crops(crop_name),
          buyer:buyer_id(name, avatar_url),
          farmer:farmer_id(name, avatar_url)
        ''')
        .or('buyer_id.eq.$userId,farmer_id.eq.$userId')
        .order('last_message_at', ascending: false);

    // Get blocked users to filter them out
    final blockedIds = await getBlockedUserIds(userId);

    return (response as List).map((json) {
      // Determine who is the "other user"
      final isBuyer = json['buyer_id'] == userId;
      final otherUser = isBuyer ? json['farmer'] : json['buyer'];
      
      // Check if archived or deleted for this user
      final isArchived = isBuyer 
          ? (json['is_archived_by_buyer'] ?? false)
          : (json['is_archived_by_farmer'] ?? false);
      final isDeleted = isBuyer
          ? (json['deleted_by_buyer'] ?? false)
          : (json['deleted_by_farmer'] ?? false);

      return Conversation.fromJson({
        ...json,
        'other_user_name': otherUser?['name'],
        'other_user_avatar': otherUser?['avatar_url'],
        'crop_name': json['crops']?['crop_name'],
        'is_archived': isArchived,
        'is_deleted': isDeleted,
      });
    }).where((conv) {
      // Only return archived conversations that aren't deleted or blocked
      final otherUserId = conv.buyerId == userId ? conv.farmerId : conv.buyerId;
      return conv.isArchived && !conv.isDeleted && !blockedIds.contains(otherUserId);
    }).toList();
  }

  /// Set typing indicator for current user in a conversation
  /// Auto-expires after 5 seconds via DB trigger
  @override
  Future<void> setTyping(String conversationId, String userId, bool isTyping) async {
    try {
      if (isTyping) {
        // Upsert typing indicator
        await _supabase.from('typing_indicators').upsert({
          'conversation_id': conversationId,
          'user_id': userId,
          'updated_at': DateTime.now().toIso8601String(),
        });
      } else {
        // Remove typing indicator
        await _supabase
            .from('typing_indicators')
            .delete()
            .eq('conversation_id', conversationId)
            .eq('user_id', userId);
      }
    } catch (e) {
      // Silently fail - typing indicators are non-critical
      print('Error setting typing indicator: $e');
    }
  }

  /// Subscribe to typing indicators for a conversation
  /// Returns stream of user IDs who are currently typing
  @override
  Stream<List<String>> subscribeToTypingIndicators(String conversationId, String currentUserId) {
    return _supabase
        .from('typing_indicators')
        .stream(primaryKey: ['conversation_id', 'user_id'])
        .eq('conversation_id', conversationId)
        .map((data) {
          // Filter out current user and return list of typing user IDs
          return (data as List)
              .where((item) => item['user_id'] != currentUserId)
              .where((item) {
                // Only include recent indicators (last 5 seconds)
                final updatedAt = DateTime.parse(item['updated_at'] as String);
                return DateTime.now().difference(updatedAt).inSeconds < 5;
              })
              .map((item) => item['user_id'] as String)
              .toList();
        });
  }
}
