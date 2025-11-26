import '../entities/user.dart';
import '../entities/response_time_data.dart';

/// Authentication repository interface
/// Defines the contract for authentication operations
abstract class AuthRepository {
  /// Get current authenticated user
  Future<User?> getCurrentUser();
  
  /// Get user by ID (for viewing public profiles)
  Future<User?> getUserById(String userId);
  
  /// Sign in with email and password
  Future<User> signIn({
    required String email,
    required String password,
  });
  
  /// Sign up new user
  Future<User> signUp({
    required String email,
    required String password,
    required String name,
    required UserRole role,
    required String locationCounty,
    String? locationSubcounty,
    String? phone,
  });
  
  /// Sign out current user
  Future<void> signOut();
  
  /// Update user profile
  Future<User> updateProfile({
    required String userId,
    String? name,
    String? phone,
    String? bio,
    String? avatarUrl,
    String? locationCounty,
    String? locationSubcounty,
  });
  
  /// Stream of authentication state changes
  Stream<User?> authStateChanges();
  
  /// Send password reset email
  Future<void> resetPassword({required String email});
  
  /// Update user password
  Future<void> updatePassword({required String password});
  
  /// Update user email (requires verification)
  Future<void> updateEmail({required String email});
  
  /// Update user role (switch between farmer and buyer)
  /// Optional [reason] parameter for audit trail logging
  Future<User> updateRole({
    required String userId,
    required UserRole newRole,
    String? reason,
  });
  
  /// Delete user account and all associated data
  /// Returns JSON with deletion counts for confirmation
  Future<Map<String, dynamic>> deleteAccount({required String userId});
  
  /// Get user's average response time
  /// Used to show "Usually responds within X" trust signal
  Future<ResponseTimeData?> getUserResponseTime(String userId);
}
