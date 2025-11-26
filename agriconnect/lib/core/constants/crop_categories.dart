import '../../domain/entities/crop.dart';

/// Crop categories constant list
class CropCategories {
  static const List<CropCategory> all = [
    CropCategory.vegetables,
    CropCategory.fruits,
    CropCategory.grains,
    CropCategory.legumes,
    CropCategory.dairy,
    CropCategory.poultry,
    CropCategory.livestock,
    CropCategory.herbs,
  ];

  static const Map<CropCategory, String> icons = {
    CropCategory.vegetables: '🥬',
    CropCategory.fruits: '🍎',
    CropCategory.grains: '🌾',
    CropCategory.legumes: '🫘',
    CropCategory.dairy: '🥛',
    CropCategory.poultry: '🐔',
    CropCategory.livestock: '🐄',
    CropCategory.herbs: '🌿',
  };

  static String getIcon(CropCategory category) {
    return icons[category] ?? '🌾';
  }
}
