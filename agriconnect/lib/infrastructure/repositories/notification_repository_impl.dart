import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../domain/entities/notification.dart';
import '../../domain/repositories/notification_repository.dart';
import '../services/supabase_service.dart';

class NotificationRepositoryImpl implements NotificationRepository {
  final SupabaseClient _supabase = SupabaseService.client;
  static const uuid = Uuid();

  /// Get current user ID
  String get _currentUserId {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      throw Exception('User not authenticated');
    }
    return userId;
  }

  @override
  Future<List<Notification>> getNotifications() async {
    final response = await _supabase
        .from('notifications')
        .select()
        .eq('user_id', _currentUserId)
        .order('created_at', ascending: false);

    return (response as List)
        .map((json) => Notification.fromJson(json))
        .toList();
  }

  @override
  Future<List<Notification>> getUnreadNotifications() async {
    final response = await _supabase
        .from('notifications')
        .select()
        .eq('user_id', _currentUserId)
        .eq('is_read', false)
        .order('created_at', ascending: false);

    return (response as List)
        .map((json) => Notification.fromJson(json))
        .toList();
  }

  @override
  Future<Notification?> getNotificationById(String id) async {
    final response = await _supabase
        .from('notifications')
        .select()
        .eq('id', id)
        .eq('user_id', _currentUserId)
        .maybeSingle();

    if (response == null) return null;
    return Notification.fromJson(response);
  }

  @override
  Future<Notification> markAsRead(String notificationId) async {
    final response = await _supabase
        .from('notifications')
        .update({
          'is_read': true,
          'read_at': DateTime.now().toIso8601String(),
        })
        .eq('id', notificationId)
        .eq('user_id', _currentUserId)
        .select()
        .single();

    return Notification.fromJson(response);
  }

  @override
  Future<int> markAllAsRead() async {
    // Use the database function for atomic operation
    final response = await _supabase
        .rpc('mark_all_notifications_read', params: {
      'p_user_id': _currentUserId,
    });

    return response as int;
  }

  @override
  Future<void> deleteNotification(String notificationId) async {
    await _supabase
        .from('notifications')
        .delete()
        .eq('id', notificationId)
        .eq('user_id', _currentUserId);
  }

  @override
  Future<int> getUnreadCount() async {
    // Use the database function for optimized count
    final response = await _supabase
        .rpc('get_unread_notifications_count', params: {
      'p_user_id': _currentUserId,
    });

    return response as int;
  }

  @override
  Future<Notification> createNotification({
    required String userId,
    required NotificationType type,
    required String title,
    required String body,
    Map<String, dynamic>? data,
    String? actionUrl,
    DateTime? expiresAt,
  }) async {
    // Use database function for smart deduplication
    // This centralizes the logic and is more efficient (single roundtrip)
    final response = await _supabase.rpc('create_notification_smart', params: {
      'p_user_id': userId,
      'p_type': type.value,
      'p_title': title,
      'p_body': body,
      'p_data': data ?? {},
      'p_action_url': actionUrl,
      'p_expires_at': expiresAt?.toIso8601String(),
    });

    // Fetch the created/updated notification
    final notification = await _supabase
        .from('notifications')
        .select()
        .eq('id', response)
        .single();

    return Notification.fromJson(notification);
  }

  @override
  Stream<List<Notification>> watchNotifications() {
    // Use Supabase Realtime for instant notifications
    return _supabase
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', _currentUserId)
        .order('created_at', ascending: false)
        .map((data) => data.map((json) => Notification.fromJson(json)).toList())
        .handleError((error) {
          print('Error in notifications stream: $error');
          // Fallback to polling on error
          return Stream.periodic(const Duration(seconds: 5), (_) async {
            return await getNotifications();
          }).asyncMap((future) => future);
        });
  }

  @override
  Stream<int> watchUnreadCount() {
    // Calculate unread count from the realtime stream
    return watchNotifications().map((notifications) => 
      notifications.where((n) => !n.isRead).length
    );
  }

  @override
  Future<int> cleanupExpiredNotifications() async {
    // Admin/system function - requires elevated permissions
    final response = await _supabase
        .rpc('cleanup_expired_notifications');

    return response as int;
  }

  /// Helper: Create message notification
  /// Called when a new message is sent in a conversation
  Future<void> createMessageNotification({
    required String recipientUserId,
    required String senderName,
    required String senderId,
    required String conversationId,
    required String messageId,
    required String messageBody,
  }) async {
    await createNotification(
      userId: recipientUserId,
      type: NotificationType.message,
      title: 'New message from $senderName',
      body: messageBody.length > 100 
          ? '${messageBody.substring(0, 97)}...' 
          : messageBody,
      data: {
        'sender_id': senderId,
        'sender_name': senderName,
        'conversation_id': conversationId,
        'message_id': messageId,
      },
      actionUrl: '/messages/$conversationId',
      expiresAt: DateTime.now().add(const Duration(days: 7)),
    );
  }

  /// Helper: Create crop view notification
  /// Called when someone views a crop listing
  /// Database function will batch multiple views into counts
  Future<void> createCropViewNotification({
    required String cropOwnerId,
    required String cropId,
    required String cropName,
    required int viewCount,
  }) async {
    await createNotification(
      userId: cropOwnerId,
      type: NotificationType.view,
      title: 'Your listing was viewed',
      body: '$cropName has been viewed 1 times', // Database will update count if batched
      data: {
        'crop_id': cropId,
        'crop_name': cropName,
        'view_count': viewCount,
      },
      actionUrl: '/crops/$cropId',
      expiresAt: DateTime.now().add(const Duration(days: 7)),
    );
  }

  /// Helper: Create crop saved notification
  /// Called when someone saves/bookmarks a crop listing
  /// Will batch multiple saves into "X people saved..." counts
  Future<void> createCropSavedNotification({
    required String cropOwnerId,
    required String cropId,
    required String cropName,
    required String saverName,
  }) async {
    await createNotification(
      userId: cropOwnerId,
      type: NotificationType.save,
      title: 'Your listing was saved',
      body: '1 person saved your listing', // Will update to "X people saved..." if batched
      data: {
        'crop_id': cropId,
        'crop_name': cropName,
        'saver_name': saverName, // Keep first saver's name in data
      },
      actionUrl: '/crops/$cropId',
      expiresAt: DateTime.now().add(const Duration(days: 7)),
    );
  }

  /// Helper: Create inquiry notification
  /// Called when someone starts a conversation about a crop
  Future<void> createInquiryNotification({
    required String farmerId,
    required String buyerName,
    required String buyerId,
    required String cropName,
    required String cropId,
    required String conversationId,
  }) async {
    await createNotification(
      userId: farmerId,
      type: NotificationType.inquiry,
      title: 'New inquiry about your listing',
      body: '$buyerName is interested in $cropName',
      data: {
        'buyer_id': buyerId,
        'buyer_name': buyerName,
        'crop_id': cropId,
        'crop_name': cropName,
        'conversation_id': conversationId,
      },
      actionUrl: '/messages/$conversationId',
      expiresAt: DateTime.now().add(const Duration(days: 7)),
    );
  }

  /// Helper: Create expiry warning notification
  /// Called by cron job for listings expiring in 3 days
  Future<void> createExpiryWarningNotification({
    required String userId,
    required String cropId,
    required String cropName,
    required DateTime expiryDate,
  }) async {
    final daysLeft = expiryDate.difference(DateTime.now()).inDays;
    
    await createNotification(
      userId: userId,
      type: NotificationType.expiryWarning,
      title: 'Listing expiring soon',
      body: 'Your listing "$cropName" expires in $daysLeft days',
      data: {
        'crop_id': cropId,
        'crop_name': cropName,
        'expiry_date': expiryDate.toIso8601String(),
      },
      actionUrl: '/crops/$cropId',
      expiresAt: expiryDate,
    );
  }

  /// Helper: Create expired notification
  /// Called when a listing expires
  Future<void> createExpiredNotification({
    required String userId,
    required String cropId,
    required String cropName,
  }) async {
    await createNotification(
      userId: userId,
      type: NotificationType.expired,
      title: 'Listing expired',
      body: 'Your listing "$cropName" has expired',
      data: {
        'crop_id': cropId,
        'crop_name': cropName,
      },
      actionUrl: '/my-listings',
      expiresAt: DateTime.now().add(const Duration(days: 7)),
    );
  }

  /// Helper: Create sold notification
  /// Called when a crop is marked as sold
  Future<void> createSoldNotification({
    required String userId,
    required String cropId,
    required String cropName,
  }) async {
    await createNotification(
      userId: userId,
      type: NotificationType.sold,
      title: 'Listing marked as sold',
      body: 'Congratulations! Your listing "$cropName" has been marked as sold',
      data: {
        'crop_id': cropId,
        'crop_name': cropName,
      },
      actionUrl: '/my-listings',
      expiresAt: DateTime.now().add(const Duration(days: 7)),
    );
  }

  /// Helper: Create admin warning notification
  /// Called by admin to warn user about policy violations
  Future<void> createAdminWarningNotification({
    required String userId,
    required String reason,
    String? relatedCropId,
  }) async {
    await createNotification(
      userId: userId,
      type: NotificationType.adminWarning,
      title: 'Warning from AgriConnect',
      body: reason,
      data: {
        'reason': reason,
        if (relatedCropId != null) 'crop_id': relatedCropId,
      },
      actionUrl: '/settings',
    );
  }

  /// Helper: Create admin suspension notification
  /// Called when user account is suspended
  Future<void> createAdminSuspensionNotification({
    required String userId,
    required String reason,
    required DateTime suspensionUntil,
  }) async {
    await createNotification(
      userId: userId,
      type: NotificationType.adminSuspension,
      title: 'Account Suspended',
      body: 'Your account has been suspended. Reason: $reason',
      data: {
        'reason': reason,
        'suspended_until': suspensionUntil.toIso8601String(),
      },
      actionUrl: '/settings',
    );
  }

  /// Helper: Create admin ban notification
  /// Called when user account is permanently banned
  Future<void> createAdminBanNotification({
    required String userId,
    required String reason,
  }) async {
    await createNotification(
      userId: userId,
      type: NotificationType.adminBan,
      title: 'Account Banned',
      body: 'Your account has been permanently banned. Reason: $reason',
      data: {
        'reason': reason,
      },
      actionUrl: '/settings',
    );
  }

  /// Helper: Create listing removed notification
  /// Called when admin removes a listing
  Future<void> createListingRemovedNotification({
    required String userId,
    required String cropId,
    required String cropName,
    required String reason,
  }) async {
    await createNotification(
      userId: userId,
      type: NotificationType.adminListingRemoved,
      title: 'Listing Removed',
      body: 'Your listing "$cropName" was removed. Reason: $reason',
      data: {
        'crop_id': cropId,
        'crop_name': cropName,
        'reason': reason,
      },
      actionUrl: '/my-listings',
      expiresAt: DateTime.now().add(const Duration(days: 30)),
    );
  }

  /// Helper: Create report outcome notification
  /// Called when a report submitted by user is resolved
  Future<void> createReportOutcomeNotification({
    required String userId,
    required String reportId,
    required String outcome,
  }) async {
    await createNotification(
      userId: userId,
      type: NotificationType.reportOutcome,
      title: 'Report Update',
      body: 'Your report has been reviewed. Outcome: $outcome',
      data: {
        'report_id': reportId,
        'outcome': outcome,
      },
      actionUrl: '/settings',
      expiresAt: DateTime.now().add(const Duration(days: 30)),
    );
  }

  /// Helper: Create system notification
  /// Called for general system announcements
  Future<void> createSystemNotification({
    required String userId,
    required String title,
    required String body,
    String? actionUrl,
  }) async {
    await createNotification(
      userId: userId,
      type: NotificationType.system,
      title: title,
      body: body,
      actionUrl: actionUrl,
      expiresAt: DateTime.now().add(const Duration(days: 30)),
    );
  }
}
