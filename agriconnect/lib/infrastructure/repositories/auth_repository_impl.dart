import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/user.dart' as app_user;
import '../../domain/entities/response_time_data.dart';
import '../../domain/repositories/auth_repository.dart';
import '../services/supabase_service.dart';
import '../../core/utils/validators.dart';
import '../../core/services/session_manager.dart';

class AuthRepositoryImpl implements AuthRepository {
  final SupabaseClient _supabase = SupabaseService.client;

  @override
  Future<app_user.User?> getCurrentUser() async {
    final authUser = SupabaseService.currentUser;
    if (authUser == null) return null;

    final response = await _supabase
        .from('profiles')
        .select()
        .eq('id', authUser.id)
        .single();

    return app_user.User.fromJson(response);
  }

  @override
  Future<app_user.User?> getUserById(String userId) async {
    try {
      final response = await _supabase
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();
      
      if (response == null) return null;
      return app_user.User.fromJson(response);
    } catch (e) {
      return null;
    }
  }

  @override
  Future<app_user.User> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final authResponse = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (authResponse.user == null) {
        throw Exception('Invalid email or password');
      }

      final profileResponse = await _supabase
          .from('profiles')
          .select()
          .eq('id', authResponse.user!.id)
          .single();

      return app_user.User.fromJson(profileResponse);
    } on AuthException catch (e) {
      throw Exception(_getAuthErrorMessage(e));
    } catch (e) {
      throw Exception('Sign in failed: ${e.toString()}');
    }
  }

  @override
  Future<app_user.User> signUp({
    required String email,
    required String password,
    required String name,
    required app_user.UserRole role,
    required String locationCounty,
    String? locationSubcounty,
    String? phone,
  }) async {
    try {
      print('SignUp: Starting registration for $email');
      
      // Step 1: Create auth user with metadata
      final authResponse = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {
          'name': name,
          'role': role.value,
          'location_county': locationCounty,
          'location_subcounty': locationSubcounty,
          'phone': phone,
        },
      );

      if (authResponse.user == null) {
        throw Exception('Failed to create account. Please try again.');
      }

      print('SignUp: Auth user created with ID: ${authResponse.user!.id}');
      print('SignUp: Session exists: ${authResponse.session != null}');

      // Step 2: Small delay to ensure auth user is fully created
      await Future.delayed(const Duration(milliseconds: 300));
      
      // Create profile manually
      final profileData = {
        'id': authResponse.user!.id,
        'email': email,
        'name': name,
        'role': role.value,
        'location_county': locationCounty,
        'location_subcounty': locationSubcounty,
        'phone': phone,
      };
      
      print('SignUp: Creating profile...');
      final profileResponse = await _supabase
          .from('profiles')
          .insert(profileData)
          .select()
          .single();
      
      print('SignUp: Profile created successfully');
      
      // If no session was created (which can happen with email confirmation),
      // explicitly sign in the user
      if (authResponse.session == null) {
        print('SignUp: No session, signing in explicitly...');
        await _supabase.auth.signInWithPassword(
          email: email,
          password: password,
        );
        print('SignUp: Explicit sign-in complete');
      }
      
      return app_user.User.fromJson(profileResponse);
    } on AuthException catch (e) {
      print('SignUp: AuthException - ${e.message}');
      throw Exception(_getAuthErrorMessage(e));
    } catch (e) {
      print('SignUp: Error - ${e.toString()}');
      throw Exception('Registration failed: ${e.toString()}');
    }
  }

  @override
  Future<void> signOut() async {
    await _supabase.auth.signOut();
    await SessionManager.clearSession();
  }

  @override
  Future<app_user.User> updateProfile({
    required String userId,
    String? name,
    String? phone,
    String? bio,
    String? avatarUrl,
    String? locationCounty,
    String? locationSubcounty,
  }) async {
    final updates = <String, dynamic>{};
    if (name != null) updates['name'] = name;
    if (phone != null) {
      // Normalize phone to E.164 format before saving
      updates['phone'] = phone.isNotEmpty ? Validators.normalizePhone(phone) : null;
    }
    if (bio != null) updates['bio'] = bio;
    if (avatarUrl != null) updates['avatar_url'] = avatarUrl;
    if (locationCounty != null) updates['location_county'] = locationCounty;
    if (locationSubcounty != null) {
      updates['location_subcounty'] = locationSubcounty;
    }

    final response = await _supabase
        .from('profiles')
        .update(updates)
        .eq('id', userId)
        .select()
        .single();

    return app_user.User.fromJson(response);
  }

  @override
  Future<void> resetPassword({required String email}) async {
    try {
      // FIX for Issue #2: Properly construct redirect URL for password reset
      
      // For web deployment, use the actual domain
      // For local development, we can use localhost
      String redirectUrl;
      
      if (kIsWeb) {
        // Web: Try to use current origin if it's http/https
        final currentUrl = Uri.base;
        if (currentUrl.scheme == 'http' || currentUrl.scheme == 'https') {
          // Use current domain (works for deployed apps)
          redirectUrl = '${currentUrl.origin}/#/reset-password';
        } else {
          // Fallback for file:// or other schemes - use localhost
          redirectUrl = 'http://localhost:3000/#/reset-password';
        }
      } else {
        // Mobile: Use deep linking (configure in Supabase dashboard)
        redirectUrl = 'agriconnect://reset-password';
      }
      
      print('Reset password redirect URL: $redirectUrl');
      
      await _supabase.auth.resetPasswordForEmail(
        email,
        redirectTo: redirectUrl,
      );
    } on AuthException catch (e) {
      print('Reset password error: ${e.message}');
      throw Exception(_getAuthErrorMessage(e));
    } catch (e) {
      print('Reset password error: ${e.toString()}');
      throw Exception('Failed to send reset email: ${e.toString()}');
    }
  }

  @override
  Future<void> updatePassword({required String password}) async {
    try {
      await _supabase.auth.updateUser(
        UserAttributes(password: password),
      );
    } on AuthException catch (e) {
      throw Exception(_getAuthErrorMessage(e));
    } catch (e) {
      throw Exception('Failed to update password: ${e.toString()}');
    }
  }

  @override
  Future<void> updateEmail({required String email}) async {
    try {
      await _supabase.auth.updateUser(
        UserAttributes(email: email),
      );
    } on AuthException catch (e) {
      throw Exception(_getAuthErrorMessage(e));
    } catch (e) {
      throw Exception('Failed to update email: ${e.toString()}');
    }
  }

  @override
  Future<app_user.User> updateRole({
    required String userId,
    required app_user.UserRole newRole,
    String? reason,
  }) async {
    try {
      print('updateRole: Updating user $userId to role ${newRole.value}');
      
      // SECURITY FIX (#29): Use secure database function instead of direct update
      // This ensures only admins can update roles with proper authorization checks
      final response = await _supabase.rpc('update_user_role', params: {
        'target_user_id': userId,
        'new_role': newRole.value,
        'change_reason': reason,
      });

      if (response is Map && response['success'] == true) {
        print('updateRole: Role updated successfully by admin');
        
        // Fetch the updated user profile
        final updatedProfile = await _supabase
            .from('profiles')
            .select()
            .eq('id', userId)
            .single();
        
        return app_user.User.fromJson(updatedProfile);
      } else {
        final error = response is Map ? response['error'] : 'Unknown error';
        throw Exception('Failed to update role: $error');
      }
    } on PostgrestException catch (e) {
      print('updateRole: PostgrestException - ${e.message}');
      
      // Provide user-friendly error messages
      if (e.message.contains('insufficient_privilege') || 
          e.message.contains('Permission denied')) {
        throw Exception('Access denied: Only administrators can update user roles');
      } else if (e.message.contains('Cannot remove the last admin')) {
        throw Exception('Cannot remove the last admin user from the system');
      } else if (e.message.contains('Invalid role')) {
        throw Exception('Invalid role specified. Must be farmer, buyer, or admin');
      }
      
      throw Exception('Failed to update role: ${e.message}');
    } catch (e) {
      print('updateRole: Error - ${e.toString()}');
      
      // Handle generic errors
      String errorMessage = e.toString();
      if (errorMessage.startsWith('Exception: ')) {
        // Already formatted, just re-throw
        rethrow;
      }
      
      throw Exception('Failed to update role: ${e.toString()}');
    }
  }

  @override
  Future<Map<String, dynamic>> deleteAccount({required String userId}) async {
    try {
      print('deleteAccount: Deleting account for user $userId');
      
      // Call the database function to delete all user data
      final response = await _supabase
          .rpc('delete_user_account', params: {
            'user_id_to_delete': userId,
          });

      print('deleteAccount: Response - $response');
      
      if (response is Map && response['success'] == true) {
        print('deleteAccount: Account deleted successfully');
        return Map<String, dynamic>.from(response);
      } else {
        final error = response is Map ? response['error'] : 'Unknown error';
        throw Exception('Failed to delete account: $error');
      }
    } on PostgrestException catch (e) {
      print('deleteAccount: PostgrestException - ${e.message}');
      throw Exception('Failed to delete account: ${e.message}');
    } catch (e) {
      print('deleteAccount: Error - ${e.toString()}');
      throw Exception('Failed to delete account: ${e.toString()}');
    }
  }

  @override
  Stream<app_user.User?> authStateChanges() {
    return _supabase.auth.onAuthStateChange.asyncMap((state) async {
      final authUser = state.session?.user;
      if (authUser == null) {
        print('authStateChanges: No auth user, returning null');
        return null;
      }

      try {
        print('authStateChanges: Fetching profile for user ${authUser.id}');
        final response = await _supabase
            .from('profiles')
            .select()
            .eq('id', authUser.id)
            .single();
        print('authStateChanges: Profile fetched successfully');
        return app_user.User.fromJson(response);
      } catch (e) {
        print('authStateChanges: Error fetching profile: $e');
        print('authStateChanges: Auth user exists but profile not found - this is a data inconsistency');
        // Don't return null here - that would make the app think user is logged out
        // Instead, let's rethrow so the error is visible
        rethrow;
      }
    });
  }

  /// Convert Supabase AuthException to user-friendly message
  String _getAuthErrorMessage(AuthException e) {
    final message = e.message.toLowerCase();
    
    // Email verification errors
    if (message.contains('email not confirmed') || 
        message.contains('not verified')) {
      return 'Your email isn\'t verified yet. You can still log in, or resend the verification email.';
    }
    
    // Login errors
    if (message.contains('invalid login credentials') || 
        message.contains('invalid password')) {
      return 'Incorrect email or password. Please try again.';
    }
    
    // Registration errors
    if (message.contains('already registered') || 
        message.contains('user already exists') ||
        message.contains('duplicate')) {
      return 'This email is already registered. Try logging in instead.';
    }
    
    if (message.contains('weak password')) {
      return 'Password is too weak. Use at least 6 characters.';
    }
    
    // Rate limiting
    if (message.contains('email_send_rate_limit') || 
        message.contains('rate limit')) {
      return 'Too many attempts. Please wait a minute and try again.';
    }
    
    // Network/connection errors
    if (message.contains('network') || 
        message.contains('connection') ||
        message.contains('timeout')) {
      return 'Network error. Please check your internet connection.';
    }
    
    // Fallback to status code
    switch (e.statusCode) {
      case '400':
        return 'Invalid request. Please check your information and try again.';
      case '401':
        return 'Incorrect email or password.';
      case '403':
        return 'Access denied. Please contact support if this persists.';
      case '404':
        return 'Account not found. Please register first.';
      case '422':
        if (message.contains('email')) {
          return 'Invalid email format. Please use a valid email address.';
        }
        if (message.contains('password')) {
          return 'Password doesn\'t meet requirements. Use at least 6 characters.';
        }
        return 'Please check your input and try again.';
      case '429':
        return 'Too many requests. Please wait a moment and try again.';
      case '500':
      case '502':
      case '503':
        return 'Server error. Please try again in a few moments.';
      default:
        // Return original message if it's user-friendly, otherwise generic message
        if (e.message.isNotEmpty && e.message.length < 100) {
          return e.message;
        }
        return 'Something went wrong. Please try again or contact support.';
    }
  }

  @override
  Future<ResponseTimeData?> getUserResponseTime(String userId) async {
    try {
      final response = await _supabase
          .rpc('get_user_avg_response_time', params: {'user_id_param': userId});
      
      if (response == null || response.isEmpty) return null;
      
      // The function returns a single row as an array, so get the first element
      final data = (response as List).first as Map<String, dynamic>;
      return ResponseTimeData.fromJson(data);
    } catch (e) {
      print('Error fetching response time: $e');
      return null;
    }
  }
}
