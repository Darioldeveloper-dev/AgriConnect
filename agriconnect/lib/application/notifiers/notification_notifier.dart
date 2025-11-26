import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/notification.dart';
import '../../domain/repositories/notification_repository.dart';
import '../../infrastructure/repositories/notification_repository_impl.dart';
import '../providers/app_providers.dart';

/// Notification actions notifier
/// Handles user actions on notifications (mark read, delete, etc.)
class NotificationNotifier extends StateNotifier<AsyncValue<void>> {
  final NotificationRepository _repository;
  final Ref _ref;

  NotificationNotifier(this._repository, this._ref)
      : super(const AsyncValue.data(null));

  /// Mark a single notification as read
  Future<void> markAsRead(String notificationId) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      await _repository.markAsRead(notificationId);
      // Refresh notification lists
      _ref.invalidate(notificationsProvider);
      _ref.invalidate(unreadNotificationsProvider);
      _ref.invalidate(unreadNotificationsCountProvider);
    });
  }

  /// Mark all notifications as read
  Future<int> markAllAsRead() async {
    state = const AsyncValue.loading();
    try {
      final count = await _repository.markAllAsRead();
      // Refresh notification lists
      _ref.invalidate(notificationsProvider);
      _ref.invalidate(unreadNotificationsProvider);
      _ref.invalidate(unreadNotificationsCountProvider);
      state = const AsyncValue.data(null);
      return count;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  /// Delete a notification
  Future<void> deleteNotification(String notificationId) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      await _repository.deleteNotification(notificationId);
      // Refresh notification lists
      _ref.invalidate(notificationsProvider);
      _ref.invalidate(unreadNotificationsProvider);
      _ref.invalidate(unreadNotificationsCountProvider);
    });
  }

  /// Create a message notification
  /// Called when a new message is sent
  Future<void> createMessageNotification({
    required String recipientUserId,
    required String senderName,
    required String senderId,
    required String conversationId,
    required String messageId,
    required String messageBody,
  }) async {
    if (_repository is! NotificationRepositoryImpl) return;
    
    final repo = _repository as NotificationRepositoryImpl;
    await repo.createMessageNotification(
      recipientUserId: recipientUserId,
      senderName: senderName,
      senderId: senderId,
      conversationId: conversationId,
      messageId: messageId,
      messageBody: messageBody,
    );
  }

  /// Create a crop view notification
  /// Called when someone views a crop listing
  Future<void> createCropViewNotification({
    required String cropOwnerId,
    required String cropId,
    required String cropName,
    required int viewCount,
  }) async {
    if (_repository is! NotificationRepositoryImpl) return;
    
    final repo = _repository as NotificationRepositoryImpl;
    await repo.createCropViewNotification(
      cropOwnerId: cropOwnerId,
      cropId: cropId,
      cropName: cropName,
      viewCount: viewCount,
    );
  }

  /// Create a crop saved notification
  /// Called when someone saves a crop listing
  Future<void> createCropSavedNotification({
    required String cropOwnerId,
    required String cropId,
    required String cropName,
    required String saverName,
  }) async {
    if (_repository is! NotificationRepositoryImpl) return;
    
    final repo = _repository as NotificationRepositoryImpl;
    await repo.createCropSavedNotification(
      cropOwnerId: cropOwnerId,
      cropId: cropId,
      cropName: cropName,
      saverName: saverName,
    );
  }

  /// Create an inquiry notification
  /// Called when someone starts a conversation about a crop
  Future<void> createInquiryNotification({
    required String farmerId,
    required String buyerName,
    required String buyerId,
    required String cropName,
    required String cropId,
    required String conversationId,
  }) async {
    if (_repository is! NotificationRepositoryImpl) return;
    
    final repo = _repository as NotificationRepositoryImpl;
    await repo.createInquiryNotification(
      farmerId: farmerId,
      buyerName: buyerName,
      buyerId: buyerId,
      cropName: cropName,
      cropId: cropId,
      conversationId: conversationId,
    );
  }

  /// Create an expiry warning notification
  /// Called by cron job for listings expiring soon
  Future<void> createExpiryWarningNotification({
    required String userId,
    required String cropId,
    required String cropName,
    required DateTime expiryDate,
  }) async {
    if (_repository is! NotificationRepositoryImpl) return;
    
    final repo = _repository as NotificationRepositoryImpl;
    await repo.createExpiryWarningNotification(
      userId: userId,
      cropId: cropId,
      cropName: cropName,
      expiryDate: expiryDate,
    );
  }

  /// Create an expired notification
  /// Called when a listing expires
  Future<void> createExpiredNotification({
    required String userId,
    required String cropId,
    required String cropName,
  }) async {
    if (_repository is! NotificationRepositoryImpl) return;
    
    final repo = _repository as NotificationRepositoryImpl;
    await repo.createExpiredNotification(
      userId: userId,
      cropId: cropId,
      cropName: cropName,
    );
  }

  /// Create a sold notification
  /// Called when a crop is marked as sold
  Future<void> createSoldNotification({
    required String userId,
    required String cropId,
    required String cropName,
  }) async {
    if (_repository is! NotificationRepositoryImpl) return;
    
    final repo = _repository as NotificationRepositoryImpl;
    await repo.createSoldNotification(
      userId: userId,
      cropId: cropId,
      cropName: cropName,
    );
  }

  /// Create an admin warning notification
  Future<void> createAdminWarningNotification({
    required String userId,
    required String reason,
    String? relatedCropId,
  }) async {
    if (_repository is! NotificationRepositoryImpl) return;
    
    final repo = _repository as NotificationRepositoryImpl;
    await repo.createAdminWarningNotification(
      userId: userId,
      reason: reason,
      relatedCropId: relatedCropId,
    );
  }

  /// Create an admin suspension notification
  Future<void> createAdminSuspensionNotification({
    required String userId,
    required String reason,
    required DateTime suspensionUntil,
  }) async {
    if (_repository is! NotificationRepositoryImpl) return;
    
    final repo = _repository as NotificationRepositoryImpl;
    await repo.createAdminSuspensionNotification(
      userId: userId,
      reason: reason,
      suspensionUntil: suspensionUntil,
    );
  }

  /// Create an admin ban notification
  Future<void> createAdminBanNotification({
    required String userId,
    required String reason,
  }) async {
    if (_repository is! NotificationRepositoryImpl) return;
    
    final repo = _repository as NotificationRepositoryImpl;
    await repo.createAdminBanNotification(
      userId: userId,
      reason: reason,
    );
  }

  /// Create a listing removed notification
  Future<void> createListingRemovedNotification({
    required String userId,
    required String cropId,
    required String cropName,
    required String reason,
  }) async {
    if (_repository is! NotificationRepositoryImpl) return;
    
    final repo = _repository as NotificationRepositoryImpl;
    await repo.createListingRemovedNotification(
      userId: userId,
      cropId: cropId,
      cropName: cropName,
      reason: reason,
    );
  }

  /// Create a report outcome notification
  Future<void> createReportOutcomeNotification({
    required String userId,
    required String reportId,
    required String outcome,
  }) async {
    if (_repository is! NotificationRepositoryImpl) return;
    
    final repo = _repository as NotificationRepositoryImpl;
    await repo.createReportOutcomeNotification(
      userId: userId,
      reportId: reportId,
      outcome: outcome,
    );
  }

  /// Create a system notification
  Future<void> createSystemNotification({
    required String userId,
    required String title,
    required String body,
    String? actionUrl,
  }) async {
    if (_repository is! NotificationRepositoryImpl) return;
    
    final repo = _repository as NotificationRepositoryImpl;
    await repo.createSystemNotification(
      userId: userId,
      title: title,
      body: body,
      actionUrl: actionUrl,
    );
  }
}
