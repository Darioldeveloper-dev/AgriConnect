import 'package:freezed_annotation/freezed_annotation.dart';

part 'admin_settings.freezed.dart';
part 'admin_settings.g.dart';

/// Admin Settings Model
/// Stores platform-wide configuration
@freezed
class AdminSettings with _$AdminSettings {
  const factory AdminSettings({
    @Default('default') String id,
    @Default(30) int listingExpiryDays,
    @Default(5) int maxImages,
    @Default(true) bool enableScamReports,
    @Default(true) bool enableQualityReports,
    @Default(true) bool enablePricingReports,
    @Default(true) bool enableOtherReports,
    DateTime? updatedAt,
    String? updatedBy,
  }) = _AdminSettings;

  factory AdminSettings.fromJson(Map<String, dynamic> json) =>
      _$AdminSettingsFromJson(json);
}
