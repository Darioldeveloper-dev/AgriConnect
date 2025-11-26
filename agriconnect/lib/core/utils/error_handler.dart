/// User-friendly error message handler
/// Converts technical exceptions to readable messages
class ErrorHandler {
  /// Error codes for support reference
  static const String ERR_NETWORK = 'NET_001';
  static const String ERR_TIMEOUT = 'NET_002';
  static const String ERR_AUTH = 'AUTH_001';
  static const String ERR_PERMISSION = 'AUTH_002';
  static const String ERR_NOT_FOUND = 'DB_001';
  static const String ERR_DUPLICATE = 'DB_002';
  static const String ERR_SERVER = 'SRV_001';
  static const String ERR_STORAGE = 'STR_001';
  static const String ERR_RATE_LIMIT = 'API_001';
  static const String ERR_VALIDATION = 'VAL_001';
  static const String ERR_UNKNOWN = 'GEN_001';

  /// Convert exception to user-friendly message
  /// FIX for Issue #81: Improved error detection and clearer messages
  static String getUserMessage(dynamic error) {
    String errorString = error.toString();
    
    // Strip common prefixes to get to the actual message
    if (errorString.startsWith('Exception: ')) {
      errorString = errorString.substring(11);
    }
    if (errorString.startsWith('Error: ')) {
      errorString = errorString.substring(7);
    }
    
    final errorLower = errorString.toLowerCase();
    
    // Image/File specific errors (common in add listing)
    if (errorLower.contains('exceeds') && errorLower.contains('mb')) {
      return 'Image too large. Please use images under 5MB. ($ERR_VALIDATION)';
    }
    
    if (errorLower.contains('invalid file type') || errorLower.contains('allowed:')) {
      return 'Invalid image format. Please use JPG, PNG, or WEBP files. ($ERR_VALIDATION)';
    }
    
    if (errorLower.contains('maximum') && errorLower.contains('images')) {
      return 'Too many images. Maximum 5 images allowed per listing. ($ERR_VALIDATION)';
    }
    
    // Form validation errors
    if (errorLower.contains('please enter') || 
        errorLower.contains('required') ||
        errorLower.contains('must not be empty')) {
      return 'Please fill in all required fields. ($ERR_VALIDATION)';
    }
    
    if (errorLower.contains('invalid price') || 
        errorLower.contains('price must be')) {
      return 'Please enter a valid price greater than zero. ($ERR_VALIDATION)';
    }
    
    if (errorLower.contains('invalid quantity') || 
        errorLower.contains('quantity must be')) {
      return 'Please enter a valid quantity greater than zero. ($ERR_VALIDATION)';
    }
    
    // Network/connection errors
    if (errorLower.contains('socket') || 
        errorLower.contains('network') ||
        errorLower.contains('connection refused') ||
        errorLower.contains('failed host lookup')) {
      return 'Network connection issue. Please check your internet and try again. ($ERR_NETWORK)';
    }
    
    // Timeout errors
    if (errorLower.contains('timeout') || errorLower.contains('timed out')) {
      return 'Request timed out. Please check your connection and try again. ($ERR_TIMEOUT)';
    }
    
    // Authentication errors
    if (errorLower.contains('jwt') || 
        errorLower.contains('auth') ||
        errorLower.contains('unauthorized') ||
        errorLower.contains('not authenticated')) {
      return 'Session expired. Please log in again. ($ERR_AUTH)';
    }
    
    // Permission errors
    if (errorLower.contains('permission') || 
        errorLower.contains('forbidden') ||
        errorLower.contains('access denied')) {
      return 'You don\'t have permission to perform this action. ($ERR_PERMISSION)';
    }
    
    // Database errors
    if (errorLower.contains('duplicate') || 
        errorLower.contains('unique constraint')) {
      return 'This item already exists. ($ERR_DUPLICATE)';
    }
    
    if (errorLower.contains('foreign key') || 
        errorLower.contains('constraint')) {
      return 'Unable to complete action. Related data may be missing. ($ERR_NOT_FOUND)';
    }
    
    // Not found errors
    if (errorLower.contains('not found') || 
        errorLower.contains('404')) {
      return 'Item not found. It may have been deleted. ($ERR_NOT_FOUND)';
    }
    
    // Rate limiting
    if (errorLower.contains('rate limit') || 
        errorLower.contains('too many requests') ||
        errorLower.contains('429')) {
      return 'Too many attempts. Please wait a moment and try again. ($ERR_RATE_LIMIT)';
    }
    
    // Storage/file errors
    if (errorLower.contains('storage') || 
        errorLower.contains('failed to upload') ||
        errorLower.contains('bucket')) {
      return 'Image upload failed. Please check your connection and try again. ($ERR_STORAGE)';
    }
    
    // Server errors
    if (errorLower.contains('500') || 
        errorLower.contains('502') ||
        errorLower.contains('503') ||
        errorLower.contains('internal server')) {
      return 'Server error. Please try again in a moment. ($ERR_SERVER)';
    }
    
    // Email errors
    if (errorLower.contains('email') && errorLower.contains('taken')) {
      return 'This email is already registered. Try logging in instead. ($ERR_DUPLICATE)';
    }
    
    // If the error message is already user-friendly (no technical jargon), return it without error code
    final hasTechnicalTerms = errorLower.contains('exception') ||
        errorLower.contains('null') ||
        errorLower.contains('undefined') ||
        errorLower.contains('stack') ||
        errorLower.contains('failed to') && !errorLower.contains('upload');
    
    if (!hasTechnicalTerms && errorString.length < 100 && errorString.length > 10) {
      // Return the original cleaned message if it's user-friendly
      return errorString;
    }
    
    // Default fallback - provide more context
    return 'Unable to complete action. Please check your entries and try again. ($ERR_UNKNOWN)';
  }
  
  /// Get error code from error message
  static String? getErrorCode(dynamic error) {
    final message = getUserMessage(error);
    final match = RegExp(r'\(([A-Z]+_\d+)\)').firstMatch(message);
    return match?.group(1);
  }
  
  /// Get message with action for SnackBar retry patterns
  static String getMessageWithRetry(dynamic error) {
    return '${getUserMessage(error)} Tap to retry.';
  }
}
