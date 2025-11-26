import '../entities/notification.dart';

/// Notification Repository Interface
/// Defines contract for notification data operations
/// Follows Clean Architecture - Domain layer doesn't know about implementation
abstract class NotificationRepository {
  /// Get all notifications for current user
  /// Returns list sorted by created_at DESC (newest first)
  Future<List<Notification>> getNotifications();

  /// Get unread notifications for current user
  /// Returns list of unread notifications sorted by created_at DESC
  Future<List<Notification>> getUnreadNotifications();

  /// Get notification by ID
  /// Returns notification if found and belongs to user, null otherwise
  Future<Notification?> getNotificationById(String id);

  /// Mark notification as read
  /// Updates is_read to true and sets read_at timestamp
  /// Returns updated notification
  Future<Notification> markAsRead(String notificationId);

  /// Mark all notifications as read for current user
  /// Uses the mark_all_notifications_read() database function
  /// Returns count of notifications updated
  Future<int> markAllAsRead();

  /// Delete notification
  /// Only allows deletion of own notifications via RLS policies
  Future<void> deleteNotification(String notificationId);

  /// Get unread notifications count
  /// Uses the get_unread_notifications_count() database function
  /// Returns count of unread notifications for current user
  Future<int> getUnreadCount();

  /// Create notification (for testing/system purposes)
  /// Uses create_notification_smart() function which handles deduplication
  /// Returns created notification
  Future<Notification> createNotification({
    required String userId,
    required NotificationType type,
    required String title,
    required String body,
    Map<String, dynamic>? data,
    String? actionUrl,
    DateTime? expiresAt,
  });

  /// Stream of notifications for current user
  /// Uses Supabase Realtime to receive instant updates
  /// Emits new list whenever a notification is added/updated/deleted
  Stream<List<Notification>> watchNotifications();

  /// Stream of unread count for current user
  /// Emits new count whenever notifications change
  Stream<int> watchUnreadCount();

  /// Delete expired notifications (admin/cron use)
  /// Uses cleanup_expired_notifications() database function
  /// Returns count of deleted notifications
  Future<int> cleanupExpiredNotifications();
}
