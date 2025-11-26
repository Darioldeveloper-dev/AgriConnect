import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../domain/entities/crop.dart';
import '../../domain/entities/notification.dart';
import '../../domain/repositories/crop_repository.dart';
import '../../infrastructure/services/storage_service.dart';
import '../providers/app_providers.dart';

/// Crop notifier provider
final cropNotifierProvider = Provider<CropNotifier>((ref) {
  return CropNotifier(ref);
});

/// Crop notifier - handles crop CRUD actions
class CropNotifier {
  final Ref _ref;

  CropNotifier(this._ref);

  CropRepository get _cropRepo => _ref.read(cropRepositoryProvider);

  /// Create new crop listing with images
  /// FIX for Issue #64: Added progress callback parameter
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
    required List<XFile> images,
    void Function(int current, int total, String status)? onProgress,
  }) async {
    try {
      _ref.read(loadingProvider.notifier).state = true;
      _ref.read(errorMessageProvider.notifier).state = null;

      // Step 1: Upload images to Supabase Storage with progress tracking
      final imageUrls = await StorageService.uploadCropImages(
        farmerId: farmerId,
        images: images,
        onProgress: onProgress,
      );

      // Notify progress - creating database entry
      onProgress?.call(images.length, images.length, 'Creating listing...');

      // Step 2: Create crop listing in database
      final crop = await _cropRepo.createCrop(
        farmerId: farmerId,
        cropName: cropName,
        category: category,
        price: price,
        unit: unit,
        quantityAvailable: quantityAvailable,
        locationCounty: locationCounty,
        description: description,
        locationSubcounty: locationSubcounty,
        imageUrls: imageUrls,
      );

      // Refresh crops list and category counts (both FutureProvider and StreamProvider)
      _ref.invalidate(mycropsProvider);
      _ref.invalidate(mycropsStreamProvider);
      _ref.invalidate(cropsProvider);
      _ref.invalidate(cropsStreamProvider);
      _ref.invalidate(categoryCountsProvider);
      _ref.invalidate(categoryCountsStreamProvider);

      return crop;
    } catch (e) {
      _ref.read(errorMessageProvider.notifier).state = e.toString();
      
      // If there was an error, we might want to clean up uploaded images
      // But for now, we'll let them remain (they won't be linked to any crop)
      
      rethrow;
    } finally {
      _ref.read(loadingProvider.notifier).state = false;
    }
  }

  /// Update existing crop listing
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
    List<String>? existingImageUrls,
    List<XFile>? newImages,
  }) async {
    try {
      _ref.read(loadingProvider.notifier).state = true;
      _ref.read(errorMessageProvider.notifier).state = null;

      // Upload new images if provided
      List<String> uploadedImageUrls = [];
      if (newImages != null && newImages.isNotEmpty) {
        uploadedImageUrls = await StorageService.uploadCropImages(
          farmerId: cropId, // Using cropId as farmerId for organization
          images: newImages,
        );
      }

      // Combine existing and new image URLs
      final allImageUrls = [
        ...(existingImageUrls ?? []),
        ...uploadedImageUrls,
      ];

      final crop = await _cropRepo.updateCrop(
        cropId: cropId,
        cropName: cropName,
        category: category,
        price: price,
        unit: unit,
        quantityAvailable: quantityAvailable,
        description: description,
        locationCounty: locationCounty,
        locationSubcounty: locationSubcounty,
        status: status,
        imageUrls: allImageUrls.isNotEmpty ? allImageUrls.cast<String>() : null,
      );

      // Refresh crops and category counts (both FutureProvider and StreamProvider)
      _ref.invalidate(mycropsProvider);
      _ref.invalidate(mycropsStreamProvider);
      _ref.invalidate(cropsProvider);
      _ref.invalidate(cropsStreamProvider);
      _ref.invalidate(cropProvider(cropId));
      _ref.invalidate(categoryCountsProvider);
      _ref.invalidate(categoryCountsStreamProvider);

      return crop;
    } catch (e) {
      _ref.read(errorMessageProvider.notifier).state = e.toString();
      rethrow;
    } finally {
      _ref.read(loadingProvider.notifier).state = false;
    }
  }

  /// Delete crop listing
  Future<void> deleteCrop(String cropId, List<String>? imageUrls) async {
    try {
      _ref.read(loadingProvider.notifier).state = true;
      _ref.read(errorMessageProvider.notifier).state = null;

      // Delete from database first
      await _cropRepo.deleteCrop(cropId);

      // Then delete images from storage
      if (imageUrls != null && imageUrls.isNotEmpty) {
        await StorageService.deleteCropImages(imageUrls);
      }

      // Refresh crops and category counts (both FutureProvider and StreamProvider)
      _ref.invalidate(mycropsProvider);
      _ref.invalidate(mycropsStreamProvider);
      _ref.invalidate(cropsProvider);
      _ref.invalidate(cropsStreamProvider);
      _ref.invalidate(categoryCountsProvider);
      _ref.invalidate(categoryCountsStreamProvider);
      _ref.invalidate(cropProvider(cropId));
    } catch (e) {
      _ref.read(errorMessageProvider.notifier).state = e.toString();
      rethrow;
    } finally {
      _ref.read(loadingProvider.notifier).state = false;
    }
  }

  /// Mark crop as sold
  Future<Crop> markAsSold(String cropId) async {
    return updateCrop(
      cropId: cropId,
      status: ListingStatus.sold,
    );
  }

  /// Renew expired listing (extends by 30 days)
  Future<Crop> renewListing(String cropId) async {
    try {
      _ref.read(loadingProvider.notifier).state = true;
      
      // Use database function for proper renewal with validation
      final crop = await _cropRepo.renewListing(cropId);
      
      // Invalidate providers to refresh UI (both FutureProvider and StreamProvider)
      _ref.invalidate(mycropsProvider);
      _ref.invalidate(mycropsStreamProvider);
      _ref.invalidate(cropsProvider);
      _ref.invalidate(cropsStreamProvider);
      _ref.invalidate(cropProvider(cropId));
      
      return crop;
    } catch (e) {
      _ref.read(errorMessageProvider.notifier).state = e.toString();
      rethrow;
    } finally {
      _ref.read(loadingProvider.notifier).state = false;
    }
  }

  /// Save/bookmark a crop
  Future<void> saveCrop(String userId, String cropId) async {
    try {
      await _cropRepo.toggleSaveCrop(userId, cropId);
      _ref.invalidate(savedCropsProvider);
    } catch (e) {
      _ref.read(errorMessageProvider.notifier).state = e.toString();
      rethrow;
    }
  }

  /// Unsave/remove bookmark
  Future<void> unsaveCrop(String userId, String cropId) async {
    try {
      await _cropRepo.toggleSaveCrop(userId, cropId);
      _ref.invalidate(savedCropsProvider);
    } catch (e) {
      _ref.read(errorMessageProvider.notifier).state = e.toString();
      rethrow;
    }
  }

  /// Toggle save state (returns true if now saved, false if unsaved)
  Future<bool> toggleSave(String userId, String cropId) async {
    try {
      final isSaved = await _cropRepo.toggleSaveCrop(userId, cropId);
      _ref.invalidate(savedCropsProvider);
      return isSaved;
    } catch (e) {
      _ref.read(errorMessageProvider.notifier).state = e.toString();
      rethrow;
    }
  }

  /// Increment view count
  Future<void> incrementViewCount(String cropId) async {
    try {
      await _cropRepo.incrementViewCount(cropId);
    } catch (e) {
      // Silent fail on view count
      print('Error incrementing view count: $e');
    }
  }

  /// Admin-specific update crop with additional fields
  Future<Crop> adminUpdateCrop({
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
    bool? isFeatured,
    String? adminNotes,
    List<String>? existingImageUrls,
    List<XFile>? newImages,
  }) async {
    try {
      print('🔧 AdminUpdateCrop: Starting update for crop $cropId');
      _ref.read(loadingProvider.notifier).state = true;
      _ref.read(errorMessageProvider.notifier).state = null;

      // Get crop details for farmer notification
      print('🔧 AdminUpdateCrop: Fetching current crop data...');
      final cropData = await _cropRepo.getCrop(cropId);
      print('🔧 AdminUpdateCrop: Current crop: ${cropData.cropName}');
      
      // Upload new images if provided
      List<String> uploadedImageUrls = [];
      if (newImages != null && newImages.isNotEmpty) {
        print('🔧 AdminUpdateCrop: Uploading ${newImages.length} new images...');
        uploadedImageUrls = await StorageService.uploadCropImages(
          farmerId: cropData.farmerId,
          images: newImages,
        );
        print('🔧 AdminUpdateCrop: Uploaded ${uploadedImageUrls.length} images');
      }

      // Combine existing and new image URLs
      final allImageUrls = [
        ...(existingImageUrls ?? []),
        ...uploadedImageUrls,
      ];
      print('🔧 AdminUpdateCrop: Total images: ${allImageUrls.length}');

      print('🔧 AdminUpdateCrop: Updating crop in database...');
      final crop = await _cropRepo.updateCrop(
        cropId: cropId,
        cropName: cropName,
        category: category,
        price: price,
        unit: unit,
        quantityAvailable: quantityAvailable,
        description: description,
        locationCounty: locationCounty,
        locationSubcounty: locationSubcounty,
        status: status,
        imageUrls: allImageUrls.isNotEmpty ? allImageUrls.cast<String>() : null,
      );
      print('🔧 AdminUpdateCrop: Base fields updated successfully');

      // Update admin-specific fields (featured status and notes)
      if (isFeatured != null || adminNotes != null) {
        print('🔧 AdminUpdateCrop: Updating admin fields...');
        await _cropRepo.updateAdminFields(
          cropId: cropId,
          isFeatured: isFeatured,
          adminNotes: adminNotes,
        );
        print('🔧 AdminUpdateCrop: Admin fields updated');
      }

      // Note: Status change notifications are handled in repository layer
      // - Sold status: createSoldNotification() in crop_repository_impl.dart
      // - Other status changes: Can be added here if needed with proper context

      // Refresh all relevant providers (both FutureProvider and StreamProvider)
      print('🔧 AdminUpdateCrop: Invalidating providers...');
      _ref.invalidate(mycropsProvider);
      _ref.invalidate(mycropsStreamProvider);
      _ref.invalidate(cropsProvider);
      _ref.invalidate(cropsStreamProvider);
      _ref.invalidate(cropProvider(cropId));
      _ref.invalidate(categoryCountsProvider);
      _ref.invalidate(categoryCountsStreamProvider);
      print('🔧 AdminUpdateCrop: ✅ Update completed successfully');

      return crop;
    } catch (e) {
      print('🔧 AdminUpdateCrop: ❌ ERROR - $e');
      print('🔧 AdminUpdateCrop: Stack trace: ${StackTrace.current}');
      _ref.read(errorMessageProvider.notifier).state = e.toString();
      rethrow;
    } finally {
      _ref.read(loadingProvider.notifier).state = false;
    }
  }
}
