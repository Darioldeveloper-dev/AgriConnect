import 'package:logger/logger.dart';

/// Analytics service (Sentry temporarily disabled for build)
class AnalyticsService {
  static final _logger = Logger();
  static bool _initialized = false;

  static void initialize() {
    _initialized = true;
    _logger.i('Analytics initialized (stub mode)');
  }

  static Future<void> logEvent(String name, [Map<String, dynamic>? parameters]) async {
    _logger.d('Event: $name ${parameters ?? ""}');
  }

  static Future<void> logScreenView(String screenName) async {
    _logger.d('Screen view: $screenName');
  }

  static Future<void> logSearch(String searchTerm, String category) async {
    _logger.d('Search: $searchTerm in $category');
  }

  static Future<void> logError(String errorMessage, {String? context}) async {
    _logger.e('Error: $errorMessage ${context != null ? "($context)" : ""}');
  }

  static Future<void> setUserId(String userId) async {
    _logger.d('User ID set: $userId');
  }

  static Future<void> clearUserId() async {
    _logger.d('User ID cleared');
  }

  static Future<void> setUserProperty(String name, String value) async {
    _logger.d('User property: $name = $value');
  }

  static Future<void> logConversion(String conversionName, double value) async {
    _logger.d('Conversion: $conversionName = $value');
  }

  static Future<void> logTiming(String category, String variable, int milliseconds) async {
    _logger.d('Timing: $category/$variable = ${milliseconds}ms');
  }

  static Future<void> trackSignIn(String method) async {
    _logger.d('Sign in: $method');
  }

  static Future<void> trackScreenView(String screenName) async {
    _logger.d('Screen view: $screenName');
  }
}
