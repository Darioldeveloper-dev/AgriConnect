import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';

/// Crash and error reporting service (Sentry temporarily disabled for build)
class CrashReportingService {
  static final _logger = Logger();
  static bool _initialized = false;

  static Future<void> initialize({
    required String dsn,
    String? environment,
    double sampleRate = 1.0,
    bool enableAutoSessionTracking = true,
  }) async {
    _initialized = true;
    _logger.i('Crash reporting initialized (stub mode)');
  }

  static Future<void> reportError(
    dynamic error,
    StackTrace? stackTrace, {
    String? hint,
    Map<String, dynamic>? extra,
    dynamic level,
  }) async {
    _logger.e('Error reported: $error', error: error, stackTrace: stackTrace);
  }

  static Future<void> logMessage(
    String message, {
    dynamic level,
    Map<String, dynamic>? extra,
  }) async {
    _logger.i('Message logged: $message');
  }

  static Future<void> setUser({
    String? id,
    String? email,
    String? username,
    Map<String, dynamic>? extra,
  }) async {
    _logger.d('User set: $id');
  }

  static Future<void> clearUser() async {
    _logger.d('User cleared');
  }

  static Future<void> addBreadcrumb(
    String message, {
    String? category,
    dynamic level,
    Map<String, dynamic>? data,
  }) async {
    _logger.d('Breadcrumb: $message');
  }

  static dynamic startTransaction({
    required String name,
    required String operation,
  }) {
    _logger.d('Transaction started: $name');
    return null;
  }

  static Future<void> logPerformance({
    required String operation,
    required Duration duration,
    Map<String, dynamic>? data,
  }) async {
    _logger.d('Performance: $operation took ${duration.inMilliseconds}ms');
  }
}
