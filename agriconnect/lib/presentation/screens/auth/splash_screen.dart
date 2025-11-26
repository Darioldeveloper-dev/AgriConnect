import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/services/session_manager.dart';

/// Splash screen - checks auth state on app launch
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _navigate();
  }

  Future<void> _navigate() async {
    // Wait for Supabase to restore session from storage (important for new tabs)
    await Future.delayed(const Duration(milliseconds: 500));
    
    if (!mounted) return;
    
    // Check if this is a password reset callback
    final uri = Uri.base;
    if (uri.fragment.contains('type=recovery')) {
      // This is a password reset link - wait for Supabase to process the recovery token
      // Supabase automatically exchanges the token in the URL for a session
      print('SplashScreen: Recovery link detected, waiting for Supabase to process token...');
      
      // Wait up to 10 seconds for Supabase to process the recovery token
      // Navigate immediately to reset password screen
      // The screen will handle session checking with proper loading UI
      print('SplashScreen: Recovery flow detected, navigating to reset password');
      if (!mounted) return;
      context.go('/reset-password');
      return;
    }

    // Wait for session restoration - critical for new tabs/windows (FIX for Issue #1)
    // Supabase automatically restores session from browser storage on initialization
    // but we need to give it time to complete
    var currentUser = Supabase.instance.client.auth.currentUser;
    
    // If no user yet, wait a bit longer for session restoration (up to 2 seconds)
    if (currentUser == null) {
      for (int i = 0; i < 4; i++) {
        await Future.delayed(const Duration(milliseconds: 500));
        currentUser = Supabase.instance.client.auth.currentUser;
        if (currentUser != null) break;
      }
    }
    
    if (!mounted) return;
    
    if (currentUser != null) {
      // User has a session, check if it's expired
      final isExpired = await SessionManager.isSessionExpired();
      
      if (isExpired) {
        print('SplashScreen: Session expired, logging out');
        await Supabase.instance.client.auth.signOut();
        await SessionManager.clearSession();
        if (!mounted) return;
        context.go('/login');
      } else {
        // Session is valid, update last activity
        print('SplashScreen: Valid session found, navigating to home');
        await SessionManager.updateLastActivity();
        if (!mounted) return;
        context.go('/');
      }
    } else {
      print('SplashScreen: No user, navigating to login');
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.primary,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // App Logo
            Icon(
              Icons.agriculture,
              size: 100,
              color: Colors.white,
            ),
            const SizedBox(height: 24),
            
            // App Name
            Text(
              'AgriConnect',
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            
            // Tagline
            Text(
              'Connecting Farmers',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Colors.white70,
                  ),
            ),
            Text(
              'with Fresh Produce',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Colors.white70,
                  ),
            ),
            const SizedBox(height: 48),
            
            // Loading Indicator
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}
