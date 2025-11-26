/// Crop entity - represents a crop listing
/// Matches the 'crops' table in Supabase
class Crop {
  final String id;
  final String farmerId;
  final String cropName;
  final CropCategory category;
  final double price;
  final UnitType unit;
  final int quantityAvailable;
  final String? description;
  final String locationCounty;
  final String? locationSubcounty;
  final ListingStatus status;
  final int viewCount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime expiresAt;
  final bool isNegotiable;
  
  // Admin fields
  final bool isFeatured;
  final String? adminNotes;
  
  // Additional fields from joins
  final List<String>? imageUrls;
  final String? farmerName;
  final String? farmerPhone;
  final String? farmerAvatarUrl;

  const Crop({
    required this.id,
    required this.farmerId,
    required this.cropName,
    required this.category,
    required this.price,
    required this.unit,
    required this.quantityAvailable,
    this.description,
    required this.locationCounty,
    this.locationSubcounty,
    required this.status,
    required this.viewCount,
    required this.createdAt,
    required this.updatedAt,
    required this.expiresAt,
    this.isNegotiable = false,
    this.isFeatured = false,
    this.adminNotes,
    this.imageUrls,
    this.farmerName,
    this.farmerPhone,
    this.farmerAvatarUrl,
  });

  factory Crop.fromJson(Map<String, dynamic> json) {
    return Crop(
      id: json['id'] as String,
      farmerId: json['farmer_id'] as String,
      cropName: json['crop_name'] as String,
      category: CropCategory.fromString(json['category'] as String),
      price: (json['price'] as num).toDouble(),
      unit: UnitType.fromString(json['unit'] as String),
      quantityAvailable: json['quantity_available'] as int,
      description: json['description'] as String?,
      locationCounty: json['location_county'] as String,
      locationSubcounty: json['location_subcounty'] as String?,
      status: ListingStatus.fromString(json['status'] as String),
      viewCount: json['view_count'] as int,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      expiresAt: DateTime.parse(json['expires_at'] as String),
      isNegotiable: json['is_negotiable'] as bool? ?? false,
      isFeatured: json['is_featured'] as bool? ?? false,
      adminNotes: json['admin_notes'] as String?,
      imageUrls: json['image_urls'] != null 
          ? List<String>.from(json['image_urls']) 
          : null,
      farmerName: json['farmer_name'] as String?,
      farmerPhone: json['farmer_phone'] as String?,
      farmerAvatarUrl: json['farmer_avatar_url'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'farmer_id': farmerId,
      'crop_name': cropName,
      'category': category.value,
      'price': price,
      'unit': unit.value,
      'quantity_available': quantityAvailable,
      'description': description,
      'location_county': locationCounty,
      'location_subcounty': locationSubcounty,
      'status': status.value,
      'view_count': viewCount,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'expires_at': expiresAt.toIso8601String(),
      'is_negotiable': isNegotiable,
      'is_featured': isFeatured,
      'admin_notes': adminNotes,
    };
  }

  bool get isAvailable => status == ListingStatus.available;
  bool get isExpired => status == ListingStatus.expired || expiresAt.isBefore(DateTime.now());
  String get primaryImageUrl => imageUrls?.first ?? '';
}

enum CropCategory {
  vegetables('vegetables'),
  fruits('fruits'),
  grains('grains'),
  legumes('legumes'),
  dairy('dairy'),
  livestock('livestock'),
  poultry('poultry'),
  herbs('herbs');

  final String value;
  const CropCategory(this.value);

  static CropCategory fromString(String value) {
    return CropCategory.values.firstWhere((cat) => cat.value == value);
  }
  
  String get displayName => value[0].toUpperCase() + value.substring(1);
}

enum UnitType {
  kg('kg'),
  bag90kg('bag_90kg'),
  bag50kg('bag_50kg'),
  crate('crate'),
  bunch('bunch'),
  piece('piece'),
  liter('liter'),
  dozen('dozen');

  final String value;
  const UnitType(this.value);

  static UnitType fromString(String value) {
    return UnitType.values.firstWhere((unit) => unit.value == value);
  }
  
  String get displayName {
    switch (this) {
      case UnitType.kg:
        return 'Kg';
      case UnitType.bag90kg:
        return '90kg Bag';
      case UnitType.bag50kg:
        return '50kg Bag';
      case UnitType.crate:
        return 'Crate';
      case UnitType.bunch:
        return 'Bunch';
      case UnitType.piece:
        return 'Piece';
      case UnitType.liter:
        return 'Liter';
      case UnitType.dozen:
        return 'Dozen';
    }
  }
}

enum ListingStatus {
  available('available'),
  sold('sold'),
  expired('expired');

  final String value;
  const ListingStatus(this.value);

  static ListingStatus fromString(String value) {
    return ListingStatus.values.firstWhere((status) => status.value == value);
  }
}
