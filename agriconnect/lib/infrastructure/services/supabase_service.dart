import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase service singleton
/// Provides access to Supabase client throughout the app
class SupabaseService {
  static SupabaseClient get client => Supabase.instance.client;
  
  // Auth
  static GoTrueClient get auth => client.auth;
  static User? get currentUser => auth.currentUser;
  static String? get currentUserId => currentUser?.id;
  
  // Storage
  static SupabaseStorageClient get storage => client.storage;
  
  // Realtime
  static RealtimeClient get realtime => client.realtime;
  
  /// Check if user is authenticated
  static bool get isAuthenticated => currentUser != null;
  
  /// Sign out
  static Future<void> signOut() async {
    await auth.signOut();
  }
}
