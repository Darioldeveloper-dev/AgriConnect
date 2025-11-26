import '../entities/crop.dart';
import '../entities/crop_filters.dart';

/// Crop repository interface
/// Defines the contract for crop listing operations
abstract class CropRepository {
  /// Get all available crops (with filters)
  Future<List<Crop>> getCrops(CropFilters filters);
  
  /// Get single crop by ID
  Future<Crop> getCropById(String id);
  
  /// Get crops by farmer ID
  Future<List<Crop>> getCropsByFarmer(String farmerId);
  
  /// Create new crop listing
  Future<Crop> createCrop({
    required String farmerId,
    required String cropName,
    required CropCategory category,
    required double price,
    required UnitType unit,
    required int quantityAvailable,
    required String locationCounty,
    String? description,
    String? locationSubcounty,
    List<String>? imageUrls,
  });
  
  /// Update existing crop listing
  /// Returns the updated crop
  Future<Crop> updateCrop({
    required String cropId,
    String? cropName,
    CropCategory? category,
    double? price,
    UnitType? unit,
    int? quantityAvailable,
    String? description,
    String? locationCounty,
    String? locationSubcounty,
    ListingStatus? status,
    List<String>? imageUrls,
    DateTime? expiresAt,
  });
  
  /// Delete crop listing
  Future<void> deleteCrop(String cropId);
  
  /// Increment view count
  Future<void> incrementViewCount(String cropId);
  
  /// Get saved crops for user
  Future<List<Crop>> getSavedCrops(String userId);
  
  /// Toggle save/unsave crop (returns true if now saved, false if unsaved)
  Future<bool> toggleSaveCrop(String userId, String cropId);
  
  /// Check if crop is saved by user
  Future<bool> isCropSaved(String userId, String cropId);
  
  /// Get count of available crops per category
  Future<Map<String, int>> getCategoryCounts();

  /// Get crop by ID (alias for getCropById for consistency)
  Future<Crop> getCrop(String cropId);

  /// Update admin-specific fields
  Future<void> updateAdminFields({
    required String cropId,
    bool? isFeatured,
    String? adminNotes,
  });

  /// Renew an expired listing
  /// Returns updated crop with new expiry date
  Future<Crop> renewListing(String cropId);

  // ============================================================================
  // REAL-TIME STREAMS (for instant UI synchronization)
  // ============================================================================

  /// Stream of crops with filters (real-time updates via Supabase Realtime)
  /// Automatically updates when crops are added/modified/deleted
  /// Use this for home screen and browse pages
  Stream<List<Crop>> watchCrops(CropFilters filters);

  /// Stream of farmer's crops (real-time updates)
  /// Automatically updates when farmer's listings change
  /// Use this for "My Listings" screen
  Stream<List<Crop>> watchCropsByFarmer(String farmerId);

  /// Stream of category counts (real-time updates)
  /// Automatically updates when listings are added/removed
  /// Use this for category filter badges
  Stream<Map<String, int>> watchCategoryCounts();
}
