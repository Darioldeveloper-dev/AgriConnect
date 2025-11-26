import 'package:intl/intl.dart';

/// Currency formatting utilities for AgriConnect
/// Provides consistent currency display across the app
class CurrencyFormatter {
  // Default currency (Kenya Shillings)
  static const String currencyCode = 'KES';
  static const String currencySymbol = 'KSh';
  
  /// Format price with currency symbol
  /// Example: formatPrice(1500.50) => "KSh 1,500.50"
  static String formatPrice(double price, {bool showDecimals = false}) {
    final formatter = NumberFormat.currency(
      locale: 'en_KE',
      symbol: currencySymbol,
      decimalDigits: showDecimals ? 2 : 0,
    );
    return formatter.format(price);
  }
  
  /// Format price compactly for listings (no decimals)
  /// Example: formatCompact(1500.50) => "KSh 1,500"
  static String formatCompact(double price) {
    return formatPrice(price, showDecimals: false);
  }
  
  /// Format price with unit for crop listings
  /// Example: formatWithUnit(1500, "kg") => "KSh 1,500/kg"
  static String formatWithUnit(double price, String unit, {bool showDecimals = false}) {
    return '${formatPrice(price, showDecimals: showDecimals)}/$unit';
  }
  
  /// Format range for filters
  /// Example: formatRange(100, 5000) => "KSh 100 - KSh 5,000"
  static String formatRange(double min, double max) {
    return '${formatCompact(min)} - ${formatCompact(max)}';
  }
  
  /// Get just the formatted number without symbol (for inputs)
  /// Example: formatNumber(1500.50) => "1,500.50"
  static String formatNumber(double value, {bool showDecimals = true}) {
    final formatter = NumberFormat.decimalPattern('en_KE');
    return formatter.format(showDecimals ? value : value.round());
  }
}
