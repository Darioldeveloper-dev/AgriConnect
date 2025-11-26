import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:image/image.dart' as img;
import 'package:uuid/uuid.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';

/// Storage service for uploading images to Supabase
class StorageService {
  static const String cropImagesBucket = 'crop-images';
  static const String profileImagesBucket = 'profile-images';
  static const uuid = Uuid();

  /// Upload crop images and return URLs
  /// FIX for Issue #64: Added progress callback and better error handling
  static Future<List<String>> uploadCropImages({
    required String farmerId,
    required List<XFile> images,
    void Function(int current, int total, String status)? onProgress,
  }) async {
    // Validation: Max 5 images per crop
    if (images.length > 5) {
      throw Exception('Maximum 5 images allowed per listing');
    }

    final List<String> imageUrls = [];
    final List<String> uploadedPaths = []; // For rollback on error

    try {
      for (int i = 0; i < images.length; i++) {
        final image = images[i];
        
        onProgress?.call(i + 1, images.length, 'Validating image ${i + 1}...');
        
        // Validation: File size limit (5MB)
        final bytes = await image.readAsBytes();
        const maxSizeBytes = 5 * 1024 * 1024; // 5MB
        if (bytes.length > maxSizeBytes) {
          throw Exception('Image ${i + 1} exceeds 5MB limit: ${image.name}');
        }

        // Validation: File type (jpg, jpeg, png, webp)
        final extension = (image.name.isNotEmpty && image.name.contains('.'))
            ? image.name.split('.').last.toLowerCase()
            : '';
        const allowedTypes = ['jpg', 'jpeg', 'png', 'webp'];
        if (!allowedTypes.contains(extension)) {
          throw Exception('Invalid file type for image ${i + 1}: $extension. Allowed: jpg, jpeg, png, webp');
        }
        
        try {
          // Compress image
          onProgress?.call(i + 1, images.length, 'Compressing image ${i + 1}...');
          final compressedImage = await _compressImage(image);
          
          // Generate unique filename (web-safe)
          final timestamp = DateTime.now().millisecondsSinceEpoch;
          // Use name property instead of path for web compatibility
          final extension = (image.name.isNotEmpty && image.name.contains('.'))
              ? image.name.split('.').last
              : 'jpg'; // Default to jpg if no extension
          final fileName = '$farmerId/$timestamp-${uuid.v4()}.$extension';

          // Upload to Supabase Storage
          onProgress?.call(i + 1, images.length, 'Uploading image ${i + 1} of ${images.length}...');
          await SupabaseService.storage
              .from(cropImagesBucket)
              .uploadBinary(
                fileName, 
                Uint8List.fromList(compressedImage),
                fileOptions: const FileOptions(upsert: true),
              );

          uploadedPaths.add(fileName);

          // Get public URL
          final String publicUrl = SupabaseService.storage
              .from(cropImagesBucket)
              .getPublicUrl(fileName);

          imageUrls.add(publicUrl);
          
          print('✅ Image ${i + 1}/${images.length} uploaded successfully');
        } catch (e) {
          print('❌ Failed to upload image ${i + 1}: $e');
          
          // Rollback: Clean up previously uploaded images
          if (uploadedPaths.isNotEmpty) {
            try {
              await SupabaseService.storage
                  .from(cropImagesBucket)
                  .remove(uploadedPaths);
              print('🧹 Cleaned up ${uploadedPaths.length} uploaded images after error');
            } catch (cleanupError) {
              print('⚠️ Failed to cleanup images: $cleanupError');
            }
          }
          
          throw Exception('Failed to upload image ${i + 1}: ${e.toString()}');
        }
      }

      return imageUrls;
    } catch (e) {
      // If any error occurred, ensure cleanup
      if (uploadedPaths.isNotEmpty) {
        try {
          await SupabaseService.storage
              .from(cropImagesBucket)
              .remove(uploadedPaths);
        } catch (_) {
          // Silent fail on cleanup
        }
      }
      rethrow;
    }
  }

  /// Upload profile avatar and return URL
  static Future<String> uploadProfileImage({
    required String userId,
    required XFile image,
  }) async {
    try {
      // Compress image
      final compressedImage = await _compressImage(image);
      
      // Generate filename (web-safe)
      // Use name property instead of path for web compatibility
      final extension = (image.name.isNotEmpty && image.name.contains('.'))
          ? image.name.split('.').last
          : 'jpg'; // Default to jpg if no extension
      final fileName = '$userId/avatar.$extension';

      // Upload to Supabase Storage (will overwrite existing)
      await SupabaseService.storage
          .from(profileImagesBucket)
          .uploadBinary(fileName, Uint8List.fromList(compressedImage),
              fileOptions: const FileOptions(upsert: true));

      // Get public URL
      final String publicUrl = SupabaseService.storage
          .from(profileImagesBucket)
          .getPublicUrl(fileName);

      return publicUrl;
    } catch (e) {
      throw Exception('Failed to upload profile image: $e');
    }
  }

  /// Delete crop images
  static Future<void> deleteCropImages(List<String> imageUrls) async {
    for (final url in imageUrls) {
      try {
        // Extract path from URL
        final uri = Uri.parse(url);
        final path = uri.pathSegments.skip(3).join('/');

        await SupabaseService.storage.from(cropImagesBucket).remove([path]);
      } catch (e) {
        // Continue even if delete fails
        print('Failed to delete image: $e');
      }
    }
  }

  /// Compress image to reduce file size
  /// Uses pure Dart 'image' package - works on all platforms (web, mobile, desktop)
  static Future<List<int>> _compressImage(XFile image) async {
    try {
      // Read image bytes
      final bytes = await image.readAsBytes();
      
      // Decode image
      final originalImage = img.decodeImage(bytes);
      if (originalImage == null) {
        print('Failed to decode image, using original');
        return bytes;
      }
      
      // Resize if image is too large (max 1920px on longest side for high quality)
      final resized = originalImage.width > 1920 || originalImage.height > 1920
          ? img.copyResize(
              originalImage,
              width: originalImage.width > originalImage.height ? 1920 : null,
              height: originalImage.height > originalImage.width ? 1920 : null,
            )
          : originalImage;
      
      // Encode as JPEG with consistent 85% quality
      final compressed = img.encodeJpg(resized, quality: 85);
      
      print('Image compressed: ${bytes.length} -> ${compressed.length} bytes');
      return compressed;
    } catch (e) {
      print('Compression failed: $e. Using original image.');
      // If compression fails, return original
      return await image.readAsBytes();
    }
  }
}
