import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../providers/app_providers.dart';

/// Auth notifier provider
final authNotifierProvider = Provider<AuthNotifier>((ref) {
  return AuthNotifier(ref);
});

/// Auth notifier - handles authentication actions
class AuthNotifier {
  final Ref _ref;

  AuthNotifier(this._ref);

  AuthRepository get _authRepo => _ref.read(authRepositoryProvider);

  /// Sign in with email and password
  Future<User> signIn({
    required String email,
    required String password,
  }) async {
    try {
      _ref.read(loadingProvider.notifier).state = true;
      _ref.read(errorMessageProvider.notifier).state = null;

      final user = await _authRepo.signIn(
        email: email,
        password: password,
      );

      return user;
    } catch (e) {
      _ref.read(errorMessageProvider.notifier).state = e.toString();
      rethrow;
    } finally {
      _ref.read(loadingProvider.notifier).state = false;
    }
  }

  /// Sign up new user
  Future<User> signUp({
    required String email,
    required String password,
    required String name,
    required UserRole role,
    required String locationCounty,
    String? locationSubcounty,
    String? phone,
  }) async {
    try {
      _ref.read(loadingProvider.notifier).state = true;
      _ref.read(errorMessageProvider.notifier).state = null;

      final user = await _authRepo.signUp(
        email: email,
        password: password,
        name: name,
        role: role,
        locationCounty: locationCounty,
        locationSubcounty: locationSubcounty,
        phone: phone,
      );

      return user;
    } catch (e) {
      _ref.read(errorMessageProvider.notifier).state = e.toString();
      rethrow;
    } finally {
      _ref.read(loadingProvider.notifier).state = false;
    }
  }

  /// Sign out
  Future<void> signOut() async {
    try {
      _ref.read(loadingProvider.notifier).state = true;
      await _authRepo.signOut();
    } catch (e) {
      _ref.read(errorMessageProvider.notifier).state = e.toString();
      rethrow;
    } finally {
      _ref.read(loadingProvider.notifier).state = false;
    }
  }

  /// Update profile
  Future<User> updateProfile({
    required String userId,
    String? name,
    String? phone,
    String? bio,
    String? avatarUrl,
    String? locationCounty,
    String? locationSubcounty,
  }) async {
    try {
      _ref.read(loadingProvider.notifier).state = true;
      _ref.read(errorMessageProvider.notifier).state = null;

      final user = await _authRepo.updateProfile(
        userId: userId,
        name: name,
        phone: phone,
        bio: bio,
        avatarUrl: avatarUrl,
        locationCounty: locationCounty,
        locationSubcounty: locationSubcounty,
      );

      // Refresh current user
      _ref.invalidate(currentUserProvider);

      return user;
    } catch (e) {
      _ref.read(errorMessageProvider.notifier).state = e.toString();
      rethrow;
    } finally {
      _ref.read(loadingProvider.notifier).state = false;
    }
  }

  /// Reset password - send reset email
  Future<void> resetPassword({required String email}) async {
    try {
      _ref.read(loadingProvider.notifier).state = true;
      _ref.read(errorMessageProvider.notifier).state = null;

      await _authRepo.resetPassword(email: email);
    } catch (e) {
      _ref.read(errorMessageProvider.notifier).state = e.toString();
      rethrow;
    } finally {
      _ref.read(loadingProvider.notifier).state = false;
    }
  }

  /// Update password - for password reset flow
  Future<void> updatePassword({required String password}) async {
    try {
      _ref.read(loadingProvider.notifier).state = true;
      _ref.read(errorMessageProvider.notifier).state = null;

      await _authRepo.updatePassword(password: password);
    } catch (e) {
      _ref.read(errorMessageProvider.notifier).state = e.toString();
      rethrow;
    } finally {
      _ref.read(loadingProvider.notifier).state = false;
    }
  }

  /// Update email - requires verification
  Future<void> updateEmail({required String email}) async {
    try {
      _ref.read(loadingProvider.notifier).state = true;
      _ref.read(errorMessageProvider.notifier).state = null;

      await _authRepo.updateEmail(email: email);
    } catch (e) {
      _ref.read(errorMessageProvider.notifier).state = e.toString();
      rethrow;
    } finally {
      _ref.read(loadingProvider.notifier).state = false;
    }
  }

  /// Delete account and all associated data
  Future<Map<String, dynamic>> deleteAccount({required String userId}) async {
    try {
      _ref.read(loadingProvider.notifier).state = true;
      _ref.read(errorMessageProvider.notifier).state = null;

      final result = await _authRepo.deleteAccount(userId: userId);
      
      // Sign out after successful deletion
      await signOut();
      
      return result;
    } catch (e) {
      _ref.read(errorMessageProvider.notifier).state = e.toString();
      rethrow;
    } finally {
      _ref.read(loadingProvider.notifier).state = false;
    }
  }
}
