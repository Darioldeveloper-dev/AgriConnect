/// Phone number utilities for Kenya mobile numbers
/// Handles normalization, validation, formatting, and WhatsApp URL generation
/// Supports E.164 international format (+254XXXXXXXXX)
class PhoneUtils {
  /// Normalize phone to E.164 format (+254XXXXXXXXX)
  /// 
  /// Accepts multiple input formats:
  /// - 0712345678 → +254712345678
  /// - 712345678 → +254712345678
  /// - 254712345678 → +254712345678
  /// - +254712345678 → +254712345678
  /// - +254 712 345 678 → +254712345678
  /// 
  /// Returns null if phone is null/empty or invalid format
  static String? normalize(String? phone) {
    if (phone == null || phone.isEmpty) {
      return null;
    }

    // Remove all spaces, dashes, parentheses
    String cleaned = phone.replaceAll(RegExp(r'[\s\-\(\)]'), '');

    // Remove + prefix if present
    if (cleaned.startsWith('+')) {
      cleaned = cleaned.substring(1);
    }

    // Handle different formats
    if (cleaned.startsWith('254')) {
      // Already has country code: 254712345678
      if (cleaned.length == 12) {
        return '+$cleaned';
      }
    } else if (cleaned.startsWith('0')) {
      // Local format with 0: 0712345678
      if (cleaned.length == 10) {
        return '+254${cleaned.substring(1)}';
      }
    } else if (cleaned.length == 9) {
      // Just the 9 digits: 712345678
      return '+254$cleaned';
    }

    // If none of the formats match, return null (invalid)
    return null;
  }

  /// Validate Kenya mobile phone number
  /// 
  /// Returns error message if invalid, null if valid
  /// Accepts optional fields (returns null for empty)
  /// 
  /// Valid formats:
  /// - Starts with 7 (Safaricom, Airtel: 700-799)
  /// - Starts with 1 (Telkom: 100-199)
  /// - Exactly 9 digits after +254
  static String? validate(String? value) {
    if (value == null || value.isEmpty) {
      return null; // Optional field
    }

    // Try to normalize first
    final normalized = normalize(value);
    
    if (normalized == null) {
      return 'Invalid phone format. Use: 0712345678';
    }

    // Validate Kenya mobile numbers: +254[17]XXXXXXXX
    final phoneRegex = RegExp(r'^\+254[17]\d{8}$');
    if (!phoneRegex.hasMatch(normalized)) {
      return 'Must be Kenya mobile (07XX or 01XX)';
    }

    return null; // Valid
  }

  /// Format phone for display with spaces
  /// 
  /// Examples:
  /// - +254712345678 → +254 712 345 678
  /// - +254112345678 → +254 112 345 678
  /// 
  /// Returns original string if not valid E.164 format
  static String format(String? phone) {
    if (phone == null || phone.isEmpty) {
      return '';
    }

    final normalized = normalize(phone);
    if (normalized == null || normalized.length != 13) {
      return phone; // Return original if can't normalize
    }

    // Split into groups: +254 712 345 678
    return '${normalized.substring(0, 4)} ${normalized.substring(4, 7)} ${normalized.substring(7, 10)} ${normalized.substring(10)}';
  }

  /// Generate WhatsApp URL with pre-filled message
  /// 
  /// Example:
  /// - phone: +254712345678
  /// - message: "Hi, I'm interested in your listing"
  /// - Returns: https://wa.me/254712345678?text=Hi%2C%20I%27m%20interested%20in%20your%20listing
  /// 
  /// Returns null if phone is invalid
  static String? getWhatsAppUrl(String? phone, {String? message}) {
    if (phone == null || phone.isEmpty) {
      return null;
    }

    final normalized = normalize(phone);
    if (normalized == null) {
      return null;
    }

    // WhatsApp URLs don't include the + symbol
    final phoneDigits = normalized.substring(1); // Remove +

    if (message != null && message.isNotEmpty) {
      final encodedMessage = Uri.encodeComponent(message);
      return 'https://wa.me/$phoneDigits?text=$encodedMessage';
    }

    return 'https://wa.me/$phoneDigits';
  }

  /// Check if phone number is valid (boolean)
  /// Useful for conditional logic
  static bool isValid(String? phone) {
    return validate(phone) == null && phone != null && phone.isNotEmpty;
  }

  /// Extract just the 9 digits after country code
  /// Used for input fields with +254 prefix displayed separately
  /// 
  /// Examples:
  /// - +254712345678 → 712345678
  /// - 0712345678 → 712345678
  /// - 254712345678 → 712345678
  static String? extractDigits(String? phone) {
    final normalized = normalize(phone);
    if (normalized == null) {
      return null;
    }
    // Return last 9 digits
    return normalized.substring(4);
  }
}
