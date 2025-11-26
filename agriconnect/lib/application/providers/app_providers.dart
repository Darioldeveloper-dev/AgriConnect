import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../../domain/entities/crop.dart';
import '../../domain/entities/crop_filters.dart';
import '../../domain/entities/user.dart';
import '../../domain/entities/notification.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/crop_repository.dart';
import '../../domain/repositories/message_repository.dart';
import '../../domain/repositories/notification_repository.dart';
import '../../infrastructure/repositories/auth_repository_impl.dart';
import '../../infrastructure/repositories/crop_repository_impl.dart';
import '../../infrastructure/repositories/message_repository_impl.dart';
import '../../infrastructure/repositories/notification_repository_impl.dart';
import '../notifiers/notification_notifier.dart';

// ============================================================================
// REPOSITORY PROVIDERS
// ============================================================================

/// Auth repository provider
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl();
});

/// Crop repository provider
final cropRepositoryProvider = Provider<CropRepository>((ref) {
  return CropRepositoryImpl();
});

/// Message repository provider
final messageRepositoryProvider = Provider<MessageRepository>((ref) {
  return MessageRepositoryImpl();
});

/// Notification repository provider
final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepositoryImpl();
});

/// Report repository provider (placeholder - implement when Report model is available)
final reportRepositoryProvider = Provider((ref) {
  // TODO: Implement ReportRepository when Report model is created
  throw UnimplementedError('Report repository not yet implemented');
});

// Note: adminRepositoryProvider is defined in admin_dashboard_provider.dart

// ============================================================================
// AUTH STATE PROVIDERS
// ============================================================================

/// Current user provider - listens to auth state changes
final currentUserProvider = StreamProvider<User?>((ref) {
  final authRepo = ref.watch(authRepositoryProvider);
  return authRepo.authStateChanges();
});

/// User profile provider - fetch any user's profile by ID
final userProfileProvider = FutureProvider.family<User?, String>((ref, userId) async {
  final authRepo = ref.watch(authRepositoryProvider);
  return await authRepo.getUserById(userId);
});

/// Is authenticated provider
final isAuthenticatedProvider = Provider<bool>((ref) {
  final userAsync = ref.watch(currentUserProvider);
  return userAsync.when(
    data: (user) => user != null,
    loading: () => false,
    error: (_, __) => false,
  );
});

// ============================================================================
// CONNECTIVITY PROVIDER
// ============================================================================

/// Connectivity provider - monitors network status
final connectivityProvider = StreamProvider<ConnectivityResult>((ref) {
  return Connectivity().onConnectivityChanged;
});

/// Is online provider - simple boolean for online status
final isOnlineProvider = Provider<bool>((ref) {
  final connectivityAsync = ref.watch(connectivityProvider);
  return connectivityAsync.when(
    data: (status) => status != ConnectivityResult.none,
    loading: () => true, // Assume online while checking
    error: (_, __) => true, // Assume online on error
  );
});

// ============================================================================
// CROPS PROVIDERS
// ============================================================================

/// All crops provider (with filters) - for browsing
final cropsProvider = FutureProvider.autoDispose.family<List<Crop>, CropFilters>(
  (ref, filters) async {
    final cropRepo = ref.watch(cropRepositoryProvider);
    return await cropRepo.getCrops(filters);
  },
);

/// Category counts provider - for showing badge counts on filter chips
final categoryCountsProvider = FutureProvider.autoDispose<Map<String, int>>((ref) async {
  final cropRepo = ref.watch(cropRepositoryProvider);
  return await cropRepo.getCategoryCounts();
});

/// Single crop provider - for detail screen
final cropProvider = FutureProvider.autoDispose.family<Crop, String>(
  (ref, cropId) async {
    final cropRepo = ref.watch(cropRepositoryProvider);
    return await cropRepo.getCropById(cropId);
  },
);

/// My crops provider (farmer's listings) - for my listings screen
final mycropsProvider = FutureProvider.autoDispose<List<Crop>>((ref) async {
  final userAsync = ref.watch(currentUserProvider);
  final user = userAsync.value;
  
  if (user == null) return [];
  
  final cropRepo = ref.watch(cropRepositoryProvider);
  return await cropRepo.getCropsByFarmer(user.id);
});

/// Saved crops provider - for saved crops screen
final savedCropsProvider = FutureProvider.autoDispose<List<Crop>>((ref) async {
  final userAsync = ref.watch(currentUserProvider);
  final user = userAsync.value;
  
  if (user == null) return [];
  
  final cropRepo = ref.watch(cropRepositoryProvider);
  return await cropRepo.getSavedCrops(user.id);
});

/// Check if crop is saved provider
final isCropSavedProvider = FutureProvider.autoDispose.family<bool, String>(
  (ref, cropId) async {
    final userAsync = ref.watch(currentUserProvider);
    final user = userAsync.value;
    
    if (user == null) return false;
    
    final cropRepo = ref.watch(cropRepositoryProvider);
    return await cropRepo.isCropSaved(user.id, cropId);
  },
);

// ============================================================================
// REAL-TIME CROPS PROVIDERS (Phase 3: StreamProvider Migration)
// ============================================================================

/// Real-time crops stream provider (with filters) - for browsing
/// Automatically updates when crops are added/modified/deleted via Supabase Realtime
/// Use this instead of cropsProvider for instant cross-screen synchronization
final cropsStreamProvider = StreamProvider.autoDispose.family<List<Crop>, CropFilters>(
  (ref, filters) {
    final cropRepo = ref.watch(cropRepositoryProvider);
    return cropRepo.watchCrops(filters);
  },
);

/// Real-time category counts stream provider
/// Automatically updates when listings are added/removed
final categoryCountsStreamProvider = StreamProvider.autoDispose<Map<String, int>>((ref) {
  final cropRepo = ref.watch(cropRepositoryProvider);
  return cropRepo.watchCategoryCounts();
});

/// Real-time farmer's crops stream provider - for my listings screen
/// Automatically updates when farmer's listings change
final mycropsStreamProvider = StreamProvider.autoDispose<List<Crop>>((ref) {
  final userAsync = ref.watch(currentUserProvider);
  final user = userAsync.value;
  
  if (user == null) return Stream.value([]);
  
  final cropRepo = ref.watch(cropRepositoryProvider);
  return cropRepo.watchCropsByFarmer(user.id);
});

// ============================================================================
// LOADING STATE PROVIDERS
// ============================================================================

/// Global loading state provider
final loadingProvider = StateProvider<bool>((ref) => false);

/// Error message provider
final errorMessageProvider = StateProvider<String?>((ref) => null);

// ============================================================================
// MESSAGING PROVIDERS
// ============================================================================

/// Single conversation provider
final conversationProvider = FutureProvider.autoDispose.family<dynamic, String>((ref, conversationId) async {
  final messageRepo = ref.watch(messageRepositoryProvider);
  return await messageRepo.getConversationById(conversationId);
});

/// Conversations provider
final conversationsProvider = FutureProvider.autoDispose<List<dynamic>>((ref) async {
  final userAsync = ref.watch(currentUserProvider);
  final user = userAsync.value;
  
  if (user == null) return [];
  
  final messageRepo = ref.watch(messageRepositoryProvider);
  return await messageRepo.getConversations(user.id);
});

/// Messages in a conversation provider
final messagesProvider = FutureProvider.autoDispose.family<List<dynamic>, String>(
  (ref, conversationId) async {
    final messageRepo = ref.watch(messageRepositoryProvider);
    return await messageRepo.getMessages(conversationId);
  },
);

/// Real-time messages stream provider
final messagesStreamProvider = StreamProvider.autoDispose.family<dynamic, String>(
  (ref, conversationId) {
    final messageRepo = ref.watch(messageRepositoryProvider);
    return messageRepo.subscribeToMessages(conversationId);
  },
);

/// Real-time conversations stream provider
final conversationsStreamProvider = StreamProvider.autoDispose<List<dynamic>>((ref) {
  final userAsync = ref.watch(currentUserProvider);
  final user = userAsync.value;
  
  if (user == null) return Stream.value([]);
  
  final messageRepo = ref.watch(messageRepositoryProvider);
  return messageRepo.subscribeToConversations(user.id);
});

/// Unread messages count provider
final unreadCountProvider = FutureProvider.autoDispose<int>((ref) async {
  final userAsync = ref.watch(currentUserProvider);
  final user = userAsync.value;
  
  if (user == null) return 0;
  
  final messageRepo = ref.watch(messageRepositoryProvider);
  return await messageRepo.getUnreadCount(user.id);
});

/// Typing indicators provider (who is typing in a conversation)
final typingIndicatorsProvider = StreamProvider.autoDispose.family<List<String>, String>(
  (ref, conversationId) {
    final userAsync = ref.watch(currentUserProvider);
    final user = userAsync.value;
    
    if (user == null) return Stream.value([]);
    
    final messageRepo = ref.watch(messageRepositoryProvider);
    return messageRepo.subscribeToTypingIndicators(conversationId, user.id);
  },
);

// ============================================================================
// NOTIFICATION PROVIDERS
// ============================================================================

/// All notifications provider (sorted by created_at DESC)
final notificationsProvider = FutureProvider.autoDispose<List<Notification>>((ref) async {
  final userAsync = ref.watch(currentUserProvider);
  final user = userAsync.value;
  
  if (user == null) return [];
  
  final notificationRepo = ref.watch(notificationRepositoryProvider);
  return await notificationRepo.getNotifications();
});

/// Unread notifications provider
final unreadNotificationsProvider = FutureProvider.autoDispose<List<Notification>>((ref) async {
  final userAsync = ref.watch(currentUserProvider);
  final user = userAsync.value;
  
  if (user == null) return [];
  
  final notificationRepo = ref.watch(notificationRepositoryProvider);
  return await notificationRepo.getUnreadNotifications();
});

/// Unread notifications count provider (optimized with database function)
final unreadNotificationsCountProvider = FutureProvider.autoDispose<int>((ref) async {
  final userAsync = ref.watch(currentUserProvider);
  final user = userAsync.value;
  
  if (user == null) return 0;
  
  final notificationRepo = ref.watch(notificationRepositoryProvider);
  return await notificationRepo.getUnreadCount();
});

/// Real-time notifications stream provider
/// Listens to Supabase Realtime for instant updates
final notificationsStreamProvider = StreamProvider.autoDispose<List<Notification>>((ref) {
  final userAsync = ref.watch(currentUserProvider);
  final user = userAsync.value;
  
  if (user == null) return Stream.value([]);
  
  final notificationRepo = ref.watch(notificationRepositoryProvider);
  return notificationRepo.watchNotifications();
});

/// Real-time unread count stream provider
/// Listens to Supabase Realtime for instant badge updates
final unreadNotificationsCountStreamProvider = StreamProvider.autoDispose<int>((ref) {
  final userAsync = ref.watch(currentUserProvider);
  final user = userAsync.value;
  
  if (user == null) return Stream.value(0);
  
  final notificationRepo = ref.watch(notificationRepositoryProvider);
  return notificationRepo.watchUnreadCount();
});

/// Notification notifier provider
/// Provides actions for notifications (mark read, delete, create)
final notificationNotifierProvider = StateNotifierProvider<NotificationNotifier, AsyncValue<void>>((ref) {
  final repository = ref.watch(notificationRepositoryProvider);
  return NotificationNotifier(repository, ref);
});
