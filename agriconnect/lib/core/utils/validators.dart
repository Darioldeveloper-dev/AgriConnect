/// Validation utilities for form fields
/// Matches Phase 3 specifications exactly
class Validators {
  /// Email validation
  static String? email(String? value) {
    if (value == null || value.isEmpty) {
      return 'Email is required';
    }
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegex.hasMatch(value)) {
      return 'Please enter a valid email';
    }
    return null;
  }

  /// Required field validation
  static String? required(String? value, {String? fieldName}) {
    if (value == null || value.trim().isEmpty) {
      return '${fieldName ?? 'This field'} is required';
    }
    return null;
  }

  /// Name validation (2-50 chars, letters/spaces/hyphens only)
  static String? name(String? value) {
    if (value == null || value.isEmpty) {
      return 'Name is required';
    }
    if (value.length < 2 || value.length > 50) {
      return 'Name must be 2-50 characters';
    }
    final nameRegex = RegExp(r'^[a-zA-Z\s\-]+$');
    if (!nameRegex.hasMatch(value)) {
      return 'Name can only contain letters, spaces, and hyphens';
    }
    return null;
  }

  /// Phone validation (Kenya format)
  /// 
  /// Accepts multiple formats:
  /// - 0712345678 (local format)
  /// - 712345678 (9 digits)
  /// - 254712345678 (with country code)
  /// - +254712345678 (E.164 format)
  /// 
  /// Uses PhoneUtils for flexible validation
  /// Returns null if valid or empty (optional field)
  static String? phone(String? value) {
    if (value == null || value.isEmpty) {
      return null; // Optional field
    }

    // Simple regex for basic format check before detailed validation
    final cleaned = value.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    
    // Must be digits (and optionally +)
    if (!RegExp(r'^[\+\d]+$').hasMatch(cleaned)) {
      return 'Phone can only contain numbers';
    }

    // Check length bounds (9-13 chars for valid Kenya numbers)
    if (cleaned.length < 9 || cleaned.length > 13) {
      return 'Invalid phone number length';
    }

    // Validate Kenya mobile format
    if (!cleaned.startsWith('0') && 
        !cleaned.startsWith('7') && 
        !cleaned.startsWith('1') &&
        !cleaned.startsWith('254') && 
        !cleaned.startsWith('+254')) {
      return 'Use format: 0712345678';
    }

    // Check if it's a valid Kenya mobile (7XX or 1XX series)
    final normalized = cleaned
        .replaceAll('+', '')
        .replaceAll(RegExp(r'^0'), '254')
        .replaceAll(RegExp(r'^(?!254)'), '254');
    
    if (!RegExp(r'^254[17]\d{8}$').hasMatch(normalized)) {
      return 'Must be Kenya mobile (07XX or 01XX)';
    }

    return null; // Valid
  }

  /// Password validation (minimum 6 characters)
  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  /// Confirm password validation
  static String? confirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }
    if (value != password) {
      return 'Passwords don\'t match';
    }
    return null;
  }

  /// Normalize phone number to E.164 format (+254XXXXXXXXX)
  /// 
  /// Accepts:
  /// - 0712345678 → +254712345678
  /// - 712345678 → +254712345678
  /// - 254712345678 → +254712345678
  /// - +254712345678 → +254712345678
  static String normalizePhone(String phone) {
    final cleaned = phone.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    
    // Already in correct format
    if (cleaned.startsWith('+254')) return cleaned;
    
    // Has country code but missing +
    if (cleaned.startsWith('254')) return '+$cleaned';
    
    // Local format with leading 0
    if (cleaned.startsWith('0')) return '+254${cleaned.substring(1)}';
    
    // Just the 9 digits
    return '+254$cleaned';
  }

  /// Format phone number for display (+254 712 345 678)
  static String formatPhoneDisplay(String phone) {
    final normalized = normalizePhone(phone);
    
    if (normalized.length == 13 && normalized.startsWith('+254')) {
      // +254 712 345 678
      return '${normalized.substring(0, 4)} ${normalized.substring(4, 7)} ${normalized.substring(7, 10)} ${normalized.substring(10)}';
    }
    
    return phone; // Return as-is if format unexpected
  }
}
