import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/user_action.dart';
import 'notification_repository_impl.dart';

class UserActionsRepository {
  final SupabaseClient _client;
  final NotificationRepositoryImpl? _notificationRepo;

  UserActionsRepository(this._client, [this._notificationRepo]);

  /// Warn a user (soft warning without restrictions)
  Future<void> warnUser({
    required String userId,
    required String adminId,
    required String reason,
  }) async {
    try {
      await _client.from('user_actions').insert({
        'user_id': userId,
        'action_type': 'warned',
        'reason': reason,
        'performed_by': adminId,
      });

      // Send warning notification to user
      if (_notificationRepo != null) {
        try {
          await _notificationRepo!.createAdminWarningNotification(
            userId: userId,
            reason: reason,
          );
        } catch (e) {
          // Don't fail the warning if notification fails
          print('Warning: Failed to send warning notification: $e');
        }
      }
    } catch (e) {
      throw Exception('Failed to warn user: $e');
    }
  }

  /// Suspend a user
  Future<void> suspendUser({
    required String userId,
    required String adminId,
    required String reason,
    DateTime? until,
  }) async {
    try {
      await _client.from('user_actions').insert({
        'user_id': userId,
        'action_type': 'suspended',
        'reason': reason,
        'performed_by': adminId,
        'expires_at': until?.toIso8601String(),
      });

      // Send notification to suspended user
      if (_notificationRepo != null && until != null) {
        try {
          await _notificationRepo!.createAdminSuspensionNotification(
            userId: userId,
            reason: reason,
            suspensionUntil: until,
          );
        } catch (e) {
          // Don't fail the suspension if notification fails
          print('Warning: Failed to send suspension notification: $e');
        }
      }
    } catch (e) {
      throw Exception('Failed to suspend user: $e');
    }
  }

  /// Ban a user permanently
  Future<void> banUser({
    required String userId,
    required String adminId,
    required String reason,
  }) async {
    try {
      await _client.from('user_actions').insert({
        'user_id': userId,
        'action_type': 'banned',
        'reason': reason,
        'performed_by': adminId,
      });

      // Send notification to banned user
      if (_notificationRepo != null) {
        try {
          await _notificationRepo!.createAdminBanNotification(
            userId: userId,
            reason: reason,
          );
        } catch (e) {
          // Don't fail the ban if notification fails
          print('Warning: Failed to send ban notification: $e');
        }
      }
    } catch (e) {
      throw Exception('Failed to ban user: $e');
    }
  }

  /// Unban a user
  Future<void> unbanUser({
    required String userId,
    required String adminId,
    required String reason,
  }) async {
    try {
      await _client.from('user_actions').insert({
        'user_id': userId,
        'action_type': 'unbanned',
        'reason': reason,
        'performed_by': adminId,
      });

      // Send system notification about account restoration
      if (_notificationRepo != null) {
        try {
          await _notificationRepo!.createSystemNotification(
            userId: userId,
            title: 'Account Restored',
            body: 'Your account has been unbanned. Reason: $reason',
          );
        } catch (e) {
          print('Warning: Failed to send unban notification: $e');
        }
      }
    } catch (e) {
      throw Exception('Failed to unban user: $e');
    }
  }

  /// Delete a user account
  Future<void> deleteUserAccount({
    required String userId,
    required String adminId,
    required String reason,
  }) async {
    try {
      await _client.from('user_actions').insert({
        'user_id': userId,
        'action_type': 'account_deleted',
        'reason': reason,
        'performed_by': adminId,
      });

      // Actually delete the user profile
      await _client.from('profiles').delete().eq('id', userId);
    } catch (e) {
      throw Exception('Failed to delete user: $e');
    }
  }

  /// Get active suspension for a user
  Future<UserAction?> getActiveSuspension(String userId) async {
    try {
      final response = await _client
          .from('user_actions')
          .select()
          .eq('user_id', userId)
          .eq('action_type', 'suspended')
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();

      if (response == null) return null;

      final action = UserAction.fromJson(response as Map<String, dynamic>);
      return action.isActive ? action : null;
    } catch (e) {
      throw Exception('Failed to get suspension: $e');
    }
  }

  /// Get all actions for a user
  Future<List<UserAction>> getUserActions(String userId) async {
    try {
      final response = await _client
          .from('user_actions')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      return (response as List)
          .map((json) => UserAction.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch user actions: $e');
    }
  }

  /// Get recent admin actions (for activity log)
  Future<List<UserAction>> getRecentActions({int limit = 10}) async {
    try {
      final response = await _client
          .from('user_actions')
          .select()
          .order('created_at', ascending: false)
          .limit(limit);

      return (response as List)
          .map((json) => UserAction.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch recent actions: $e');
    }
  }

  /// Check if user is currently suspended or banned
  Future<bool> isUserSuspended(String userId) async {
    try {
      final action = await getActiveSuspension(userId);
      return action != null;
    } catch (e) {
      return false;
    }
  }
}
