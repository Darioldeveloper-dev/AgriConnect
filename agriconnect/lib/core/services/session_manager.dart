import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:logger/logger.dart';

/// Session management service
/// Handles session persistence, timeout, and security features
class SessionManager {
  static final _logger = Logger();
  static const String _keyRememberMe = 'remember_me';
  static const String _keyLastActivity = 'last_activity';
  static const String _keyBiometricEnabled = 'biometric_enabled';
  static const String _keySessionTimeout = 'session_timeout_minutes';
  
  // Default session timeout: 30 days (industry standard for "Remember Me")
  static const int _defaultSessionTimeoutMinutes = 43200; // 30 days
  // Short session timeout: 30 minutes (when not remembered)
  static const int _shortSessionTimeoutMinutes = 30;

  /// Check if "Remember Me" is enabled
  static Future<bool> isRememberMeEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_keyRememberMe) ?? false;
    } catch (e) {
      _logger.e('Error checking remember me: $e');
      return false;
    }
  }

  /// Set "Remember Me" preference
  static Future<void> setRememberMe(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyRememberMe, enabled);
      _logger.d('Remember me set to: $enabled');
    } catch (e) {
      _logger.e('Error setting remember me: $e');
    }
  }

  /// Update last activity timestamp
  static Future<void> updateLastActivity() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_keyLastActivity, DateTime.now().millisecondsSinceEpoch);
    } catch (e) {
      _logger.e('Error updating last activity: $e');
    }
  }

  /// Check if session has expired
  static Future<bool> isSessionExpired() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastActivity = prefs.getInt(_keyLastActivity);
      
      if (lastActivity == null) {
        // No last activity recorded - not expired
        return false;
      }

      final rememberMe = await isRememberMeEnabled();
      final timeoutMinutes = rememberMe 
          ? _defaultSessionTimeoutMinutes 
          : _shortSessionTimeoutMinutes;

      final lastActivityTime = DateTime.fromMillisecondsSinceEpoch(lastActivity);
      final now = DateTime.now();
      final difference = now.difference(lastActivityTime);

      final expired = difference.inMinutes > timeoutMinutes;
      
      if (expired) {
        _logger.w('Session expired. Last activity: ${difference.inMinutes} minutes ago');
      }

      return expired;
    } catch (e) {
      _logger.e('Error checking session expiry: $e');
      return false;
    }
  }

  /// Get session timeout in minutes
  static Future<int> getSessionTimeout() async {
    final rememberMe = await isRememberMeEnabled();
    return rememberMe ? _defaultSessionTimeoutMinutes : _shortSessionTimeoutMinutes;
  }

  /// Clear all session data (on logout)
  static Future<void> clearSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyLastActivity);
      await prefs.remove(_keyBiometricEnabled);
      // Don't clear remember_me - user preference should persist
      _logger.d('Session cleared');
    } catch (e) {
      _logger.e('Error clearing session: $e');
    }
  }

  /// Initialize session (on login)
  static Future<void> initializeSession({bool rememberMe = false}) async {
    try {
      await setRememberMe(rememberMe);
      await updateLastActivity();
      _logger.i('Session initialized (remember me: $rememberMe)');
    } catch (e) {
      _logger.e('Error initializing session: $e');
    }
  }

  /// Check if biometric authentication is enabled
  static Future<bool> isBiometricEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_keyBiometricEnabled) ?? false;
    } catch (e) {
      _logger.e('Error checking biometric: $e');
      return false;
    }
  }

  /// Set biometric authentication preference
  static Future<void> setBiometricEnabled(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyBiometricEnabled, enabled);
      _logger.d('Biometric authentication set to: $enabled');
    } catch (e) {
      _logger.e('Error setting biometric: $e');
    }
  }

  /// Get human-readable session info
  static Future<Map<String, dynamic>> getSessionInfo() async {
    final rememberMe = await isRememberMeEnabled();
    final timeout = await getSessionTimeout();
    final expired = await isSessionExpired();
    
    final prefs = await SharedPreferences.getInstance();
    final lastActivity = prefs.getInt(_keyLastActivity);
    final lastActivityTime = lastActivity != null 
        ? DateTime.fromMillisecondsSinceEpoch(lastActivity) 
        : null;

    return {
      'remember_me': rememberMe,
      'timeout_minutes': timeout,
      'timeout_hours': (timeout / 60).round(),
      'expired': expired,
      'last_activity': lastActivityTime,
      'biometric_enabled': await isBiometricEnabled(),
    };
  }
}

/// Session activity tracker
/// Automatically updates last activity on user interaction
class SessionActivityTracker {
  static final _logger = Logger();
  static DateTime? _lastUpdate;
  static const _updateThrottle = Duration(minutes: 1); // Update at most once per minute

  /// Track user activity (call this on significant user actions)
  static Future<void> trackActivity() async {
    try {
      final now = DateTime.now();
      
      // Throttle updates to avoid excessive writes
      if (_lastUpdate != null && now.difference(_lastUpdate!) < _updateThrottle) {
        return;
      }

      await SessionManager.updateLastActivity();
      _lastUpdate = now;
      
      if (kDebugMode) {
        _logger.d('Activity tracked');
      }
    } catch (e) {
      _logger.e('Error tracking activity: $e');
    }
  }

  /// Check session validity and force logout if expired
  static Future<bool> checkAndValidateSession() async {
    try {
      final expired = await SessionManager.isSessionExpired();
      return !expired;
    } catch (e) {
      _logger.e('Error validating session: $e');
      return true; // Fail open - don't lock out user on error
    }
  }
}
