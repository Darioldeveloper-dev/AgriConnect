import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/user_action.dart';
import '../../infrastructure/repositories/user_actions_repository.dart';
import '../../infrastructure/repositories/notification_repository_impl.dart';
import 'app_providers.dart';

part 'admin_user_actions_provider.g.dart';

/// Provider for the user actions repository
@riverpod
UserActionsRepository userActionsRepository(UserActionsRepositoryRef ref) {
  final notificationRepo = ref.read(notificationRepositoryProvider) as NotificationRepositoryImpl;
  return UserActionsRepository(Supabase.instance.client, notificationRepo);
}

/// Provider for user actions management
@riverpod
class AdminUserActions extends _$AdminUserActions {
  @override
  Future<List<UserAction>> build() async {
    final repo = ref.read(userActionsRepositoryProvider);
    return await repo.getRecentActions(limit: 50);
  }

  /// Warn a user
  Future<void> warnUser({
    required String userId,
    required String reason,
  }) async {
    final repo = ref.read(userActionsRepositoryProvider);
    final user = await ref.read(currentUserProvider.future);
    final adminId = user?.id;

    if (adminId == null) {
      throw Exception('Not authenticated');
    }

    await repo.warnUser(
      userId: userId,
      adminId: adminId,
      reason: reason,
    );
    ref.invalidateSelf();
  }

  /// Suspend a user
  Future<void> suspendUser({
    required String userId,
    required String reason,
    DateTime? until,
  }) async {
    final repo = ref.read(userActionsRepositoryProvider);
    final user = await ref.read(currentUserProvider.future);
    final adminId = user?.id;

    if (adminId == null) {
      throw Exception('Not authenticated');
    }

    await repo.suspendUser(
      userId: userId,
      adminId: adminId,
      reason: reason,
      until: until,
    );
    ref.invalidateSelf();
  }

  /// Ban a user permanently
  Future<void> banUser({
    required String userId,
    required String reason,
  }) async {
    final repo = ref.read(userActionsRepositoryProvider);
    final user = await ref.read(currentUserProvider.future);
    final adminId = user?.id;

    if (adminId == null) {
      throw Exception('Not authenticated');
    }

    await repo.banUser(
      userId: userId,
      adminId: adminId,
      reason: reason,
    );
    ref.invalidateSelf();
  }

  /// Unban a user
  Future<void> unbanUser({
    required String userId,
    required String reason,
  }) async {
    final repo = ref.read(userActionsRepositoryProvider);
    final user = await ref.read(currentUserProvider.future);
    final adminId = user?.id;

    if (adminId == null) {
      throw Exception('Not authenticated');
    }

    await repo.unbanUser(
      userId: userId,
      adminId: adminId,
      reason: reason,
    );
    ref.invalidateSelf();
  }

  /// Delete a user account
  Future<void> deleteUser({
    required String userId,
    required String reason,
  }) async {
    final repo = ref.read(userActionsRepositoryProvider);
    final user = await ref.read(currentUserProvider.future);
    final adminId = user?.id;

    if (adminId == null) {
      throw Exception('Not authenticated');
    }

    await repo.deleteUserAccount(
      userId: userId,
      adminId: adminId,
      reason: reason,
    );
    ref.invalidateSelf();
  }

  /// Refresh the actions list
  Future<void> refresh() async {
    ref.invalidateSelf();
  }
}

/// Provider for checking if a user is suspended
@riverpod
Future<bool> isUserSuspended(IsUserSuspendedRef ref, String userId) async {
  final repo = ref.read(userActionsRepositoryProvider);
  return await repo.isUserSuspended(userId);
}

/// Provider for getting user's action history
@riverpod
Future<List<UserAction>> userActionHistory(
  UserActionHistoryRef ref,
  String userId,
) async {
  final repo = ref.read(userActionsRepositoryProvider);
  return await repo.getUserActions(userId);
}
