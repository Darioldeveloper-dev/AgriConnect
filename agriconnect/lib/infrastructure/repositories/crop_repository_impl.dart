import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../../domain/entities/crop.dart';
import '../../domain/entities/crop_filters.dart';
import '../../domain/repositories/crop_repository.dart';
import '../services/supabase_service.dart';
import 'notification_repository_impl.dart';

class CropRepositoryImpl implements CropRepository {
  final SupabaseClient _supabase = SupabaseService.client;

  @override
  Future<List<Crop>> getCrops(CropFilters filters) async {
    try {
      var query = _supabase
          .from('crops')
          .select('''
            *,
            crop_images(image_url),
            profiles:farmer_id(name, phone)
          ''')
          .eq('status', 'available');

    // County filter
    if (filters.county != null) {
      query = query.eq('location_county', filters.county!);
    }

    // Category filter
    if (filters.category != null) {
      query = query.eq('category', filters.category!.value);
    }

    // Search filter (crop name OR description)
    if (filters.searchQuery != null && filters.searchQuery!.isNotEmpty) {
      query = query.or(
        'crop_name.ilike.%${filters.searchQuery}%,description.ilike.%${filters.searchQuery}%'
      );
    }

    // Price range filters
    if (filters.minPrice != null) {
      query = query.gte('price', filters.minPrice!);
    }
    if (filters.maxPrice != null) {
      query = query.lte('price', filters.maxPrice!);
    }

      // Sorting and pagination
      final offset = (filters.page - 1) * filters.limit;
      final response = await query
          .order(filters.sortBy.field, ascending: filters.sortBy.ascending)
          .range(offset, offset + filters.limit - 1);
      
      return (response as List).map((json) {
        // Extract image URLs from crop_images
        final imageUrls = (json['crop_images'] as List?)
            ?.map((img) => img['image_url'] as String)
            .toList();
        
        // Extract farmer info
        final farmerData = json['profiles'];
        
        return Crop.fromJson({
          ...json,
          'image_urls': imageUrls,
          'farmer_name': farmerData?['name'],
          'farmer_phone': farmerData?['phone'],
        });
      }).toList();
    } on PostgrestException catch (e) {
      throw Exception('Failed to fetch crops: ${e.message}');
    } catch (e) {
      throw Exception('Failed to fetch crops: ${e.toString()}');
    }
  }

  @override
  Future<Crop> getCropById(String id) async {
    try {
      final response = await _supabase
          .from('crops')
          .select('''
            *,
            crop_images(image_url),
            profiles:farmer_id(name, phone, avatar_url)
          ''')
          .eq('id', id)
          .single();

      final imageUrls = (response['crop_images'] as List?)
          ?.map((img) => img['image_url'] as String)
          .toList();
      
      final farmerData = response['profiles'];

      return Crop.fromJson({
        ...response,
        'image_urls': imageUrls,
        'farmer_name': farmerData?['name'],
        'farmer_phone': farmerData?['phone'],
        'farmer_avatar_url': farmerData?['avatar_url'],
      });
    } on PostgrestException catch (e) {
      throw Exception('Crop not found: ${e.message}');
    } catch (e) {
      throw Exception('Failed to fetch crop: ${e.toString()}');
    }
  }

  @override
  Future<List<Crop>> getCropsByFarmer(String farmerId) async {
    try {
      final response = await _supabase
          .from('crops')
          .select('''
            *,
            crop_images(image_url)
          ''')
          .eq('farmer_id', farmerId)
          .order('created_at', ascending: false);

      return (response as List).map((json) {
        final imageUrls = (json['crop_images'] as List?)
            ?.map((img) => img['image_url'] as String)
            .toList();
        
        return Crop.fromJson({
          ...json,
          'image_urls': imageUrls,
        });
      }).toList();
    } on PostgrestException catch (e) {
      throw Exception('Failed to fetch farmer crops: ${e.message}');
    } catch (e) {
      throw Exception('Failed to fetch farmer crops: ${e.toString()}');
    }
  }

  @override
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
  }) async {
    try {
      // Insert crop
      final cropData = {
      'farmer_id': farmerId,
      'crop_name': cropName,
      'category': category.value,
      'price': price,
      'unit': unit.value,
      'quantity_available': quantityAvailable,
      'location_county': locationCounty,
      'location_subcounty': locationSubcounty,
      'description': description,
    };

    final cropResponse = await _supabase
        .from('crops')
        .insert(cropData)
        .select()
        .single();

    final cropId = cropResponse['id'] as String;

    // Insert images if provided
    if (imageUrls != null && imageUrls.isNotEmpty) {
      final imageData = imageUrls.asMap().entries.map((entry) {
        return {
          'crop_id': cropId,
          'image_url': entry.value,
          'display_order': entry.key,
        };
      }).toList();

        await _supabase.from('crop_images').insert(imageData);
      }

      return getCropById(cropId);
    } on PostgrestException catch (e) {
      throw Exception('Failed to create crop listing: ${e.message}');
    } catch (e) {
      throw Exception('Failed to create crop listing: ${e.toString()}');
    }
  }

  @override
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
  }) async {
    try {
      print('🔧 UpdateCrop: description parameter = "$description"');
      final updates = <String, dynamic>{};
    if (cropName != null) updates['crop_name'] = cropName;
    if (category != null) updates['category'] = category.value;
    if (price != null) updates['price'] = price;
    if (unit != null) updates['unit'] = unit.value;
    if (quantityAvailable != null) {
      updates['quantity_available'] = quantityAvailable;
    }
    if (description != null) {
      updates['description'] = description;
      print('🔧 UpdateCrop: Adding description to updates');
    } else {
      print('🔧 UpdateCrop: description is null, not updating');
    }
    if (locationCounty != null) updates['location_county'] = locationCounty;
    if (locationSubcounty != null) {
      updates['location_subcounty'] = locationSubcounty;
    }
    if (status != null) updates['status'] = status.value;
    if (expiresAt != null) updates['expires_at'] = expiresAt.toIso8601String();

    await _supabase.from('crops').update(updates).eq('id', cropId);
    
    // Create notification if status changed to sold
    if (status == ListingStatus.sold) {
      try {
        final crop = await getCropById(cropId);
        final notificationRepo = NotificationRepositoryImpl();
        await notificationRepo.createSoldNotification(
          userId: crop.farmerId,
          cropId: cropId,
          cropName: cropName ?? crop.cropName,
        );
      } catch (e) {
        // Don't fail update if notification fails
        print('Failed to create sold notification: $e');
      }
    }

    // Update images if provided
    if (imageUrls != null) {
      // Delete all existing crop images
      await _supabase.from('crop_images').delete().eq('crop_id', cropId);

      // Insert new images
      if (imageUrls.isNotEmpty) {
        final imageRecords = imageUrls.asMap().entries.map((entry) {
          return {
            'crop_id': cropId,
            'image_url': entry.value,
            'display_order': entry.key,
          };
        }).toList();

          await _supabase.from('crop_images').insert(imageRecords);
        }
      }

      return getCropById(cropId);
    } on PostgrestException catch (e) {
      throw Exception('Failed to update crop: ${e.message}');
    } catch (e) {
      throw Exception('Failed to update crop: ${e.toString()}');
    }
  }

  @override
  Future<void> deleteCrop(String cropId) async {
    try {
      await _supabase.from('crops').delete().eq('id', cropId);
    } on PostgrestException catch (e) {
      throw Exception('Failed to delete crop: ${e.message}');
    } catch (e) {
      throw Exception('Failed to delete crop: ${e.toString()}');
    }
  }

  @override
  Future<void> incrementViewCount(String cropId) async {
    try {
      // Get current user ID (null if not logged in)
      final currentUser = await _supabase.auth.getUser();
      final userId = currentUser.user?.id;
      
      // Generate/retrieve session ID for anonymous users
      final prefs = await SharedPreferences.getInstance();
      String sessionId = prefs.getString('viewer_session_id') ?? '';
      if (sessionId.isEmpty) {
        sessionId = const Uuid().v4();
        await prefs.setString('viewer_session_id', sessionId);
      }
      
      // Call smart increment function (returns true if view was counted)
      final result = await _supabase.rpc('increment_crop_view_smart', params: {
        'crop_uuid': cropId,
        'viewer_user_id': userId,
        'viewer_session_id': sessionId,
      });
      
      final viewCounted = result as bool? ?? false;
      
      // Only send milestone notifications if view was actually counted
      if (viewCounted) {
        try {
          final crop = await getCropById(cropId);
          final viewCount = crop.viewCount ?? 0;
          
          // Send notification at milestone view counts: 10, 50, 100, 500, 1000
          if ([10, 50, 100, 500, 1000].contains(viewCount)) {
            final notificationRepo = NotificationRepositoryImpl();
            await notificationRepo.createCropViewNotification(
              cropOwnerId: crop.farmerId,
              cropId: cropId,
              cropName: crop.cropName,
              viewCount: viewCount,
            );
          }
        } catch (e) {
          print('Failed to create view milestone notification: $e');
        }
      }
    } catch (e) {
      // Silently fail - view count increment is not critical
      print('Error incrementing view count: $e');
    }
  }

  @override
  Future<List<Crop>> getSavedCrops(String userId) async {
    try {
      final response = await _supabase
          .from('saved_crops')
          .select('''
            crop_id,
            crops!inner(
              *,
              crop_images(image_url),
              profiles:farmer_id(name, phone)
            )
          ''')
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      return (response as List).map((json) {
        final cropData = json['crops'];
        final imageUrls = (cropData['crop_images'] as List?)
            ?.map((img) => img['image_url'] as String)
            .toList();
        
        final farmerData = cropData['profiles'];

        return Crop.fromJson({
          ...cropData,
          'image_urls': imageUrls,
          'farmer_name': farmerData?['name'],
          'farmer_phone': farmerData?['phone'],
        });
      }).toList();
    } on PostgrestException catch (e) {
      throw Exception('Failed to fetch saved crops: ${e.message}');
    } catch (e) {
      throw Exception('Failed to fetch saved crops: ${e.toString()}');
    }
  }

  @override
  Future<bool> toggleSaveCrop(String userId, String cropId) async {
    try {
      final isSaved = await isCropSaved(userId, cropId);
    
    if (isSaved) {
      // Unsave
      await _supabase
          .from('saved_crops')
          .delete()
          .eq('user_id', userId)
          .eq('crop_id', cropId);
      return false;
    } else {
        // Save
        await _supabase.from('saved_crops').insert({
          'user_id': userId,
          'crop_id': cropId,
        });
        
        // Create notification for crop owner
        try {
          final crop = await getCropById(cropId);
          if (crop.farmerId != userId) { // Don't notify if saving own crop
            final saverProfile = await _supabase
                .from('profiles')
                .select('name')
                .eq('id', userId)
                .single();
            
            final notificationRepo = NotificationRepositoryImpl();
            await notificationRepo.createCropSavedNotification(
              cropOwnerId: crop.farmerId,
              cropId: cropId,
              cropName: crop.cropName,
              saverName: saverProfile['name'] ?? 'Someone',
            );
          }
        } catch (e) {
          // Don't fail save if notification fails
          print('Failed to create save notification: $e');
        }
        
        return true;
      }
    } on PostgrestException catch (e) {
      throw Exception('Failed to save/unsave crop: ${e.message}');
    } catch (e) {
      throw Exception('Failed to save/unsave crop: ${e.toString()}');
    }
  }

  @override
  Future<bool> isCropSaved(String userId, String cropId) async {
    try {
      final response = await _supabase
          .from('saved_crops')
          .select()
          .eq('user_id', userId)
          .eq('crop_id', cropId);

      return (response as List).isNotEmpty;
    } catch (e) {
      // Return false if check fails
      return false;
    }
  }

  @override
  Future<Map<String, int>> getCategoryCounts() async {
    try {
      // Get all available crops grouped by category
      final response = await _supabase
          .from('crops')
          .select('category')
          .eq('status', 'available');

      final crops = response as List;
      final counts = <String, int>{};

      // Count crops per category
      for (final crop in crops) {
        final category = crop['category'] as String;
        counts[category] = (counts[category] ?? 0) + 1;
      }

      return counts;
    } on PostgrestException catch (e) {
      throw Exception('Failed to get category counts: ${e.message}');
    } catch (e) {
      throw Exception('Failed to get category counts: ${e.toString()}');
    }
  }

  @override
  Future<Crop> getCrop(String cropId) async {
    return getCropById(cropId);
  }

  @override
  Future<void> updateAdminFields({
    required String cropId,
    bool? isFeatured,
    String? adminNotes,
  }) async {
    try {
      final updates = <String, dynamic>{};
      
      if (isFeatured != null) {
        updates['is_featured'] = isFeatured;
      }
      
      if (adminNotes != null) {
        updates['admin_notes'] = adminNotes;
      }

      if (updates.isEmpty) {
        return; // Nothing to update
      }

      await _supabase
          .from('crops')
          .update(updates)
          .eq('id', cropId);
    } on PostgrestException catch (e) {
      throw Exception('Failed to update admin fields: ${e.message}');
    } catch (e) {
      throw Exception('Failed to update admin fields: ${e.toString()}');
    }
  }

  @override
  Future<Crop> renewListing(String cropId) async {
    try {
      // Call database function to renew listing
      final response = await _supabase.rpc(
        'renew_expired_listing',
        params: {'p_listing_id': cropId},
      );

      // Check if renewal was successful
      if (response == null || response['success'] != true) {
        throw Exception('Failed to renew listing: ${response?['message'] ?? 'Unknown error'}');
      }

      // Fetch and return the updated crop
      final crop = await getCropById(cropId);
      return crop;
    } on PostgrestException catch (e) {
      // Database function throws specific errors
      if (e.code == '42P01') {
        throw Exception('Listing not found');
      } else if (e.code == '42501') {
        throw Exception('Unauthorized: Only the listing owner can renew');
      } else if (e.code == '23P01') {
        throw Exception('Cannot renew: Listing is not expired');
      } else {
        throw Exception('Failed to renew listing: ${e.message}');
      }
    } catch (e) {
      throw Exception('Failed to renew listing: ${e.toString()}');
    }
  }

  // ============================================================================
  // REAL-TIME STREAMS (Phase 2: Repository Layer)
  // ============================================================================

  @override
  Stream<List<Crop>> watchCrops(CropFilters filters) {
    try {
      // Start with base query on crops table with Realtime subscription
      var query = _supabase
          .from('crops')
          .stream(primaryKey: ['id'])
          .eq('status', 'available');

      // Note: Supabase stream() doesn't support .select() with joins yet
      // We'll subscribe to crops table, then enrich with farmer data
      return query
          .map((data) {
            // 🔴 DIAGNOSTIC: Log every Realtime event received
            print('🔴 REALTIME EVENT: Received ${data.length} crops from database');
            if (data.isNotEmpty) {
              print('   Sample IDs: ${data.take(3).map((c) => c['id']).join(', ')}...');
            }
            return data;
          })
          .asyncMap((data) async {
        // Apply filters on the stream data
        var filteredData = data;

        // County filter
        if (filters.county != null) {
          filteredData = filteredData.where((json) => 
            json['location_county'] == filters.county
          ).toList();
        }

        // Category filter
        if (filters.category != null) {
          filteredData = filteredData.where((json) => 
            json['category'] == filters.category!.value
          ).toList();
        }

        // Search filter (crop name OR description)
        if (filters.searchQuery != null && filters.searchQuery!.isNotEmpty) {
          final searchLower = filters.searchQuery!.toLowerCase();
          filteredData = filteredData.where((json) {
            final name = (json['crop_name'] ?? '').toString().toLowerCase();
            final desc = (json['description'] ?? '').toString().toLowerCase();
            return name.contains(searchLower) || desc.contains(searchLower);
          }).toList();
        }

        // Price range filters
        if (filters.minPrice != null) {
          filteredData = filteredData.where((json) {
            final price = (json['price'] as num?)?.toDouble() ?? 0;
            return price >= filters.minPrice!;
          }).toList();
        }
        if (filters.maxPrice != null) {
          filteredData = filteredData.where((json) {
            final price = (json['price'] as num?)?.toDouble() ?? double.infinity;
            return price <= filters.maxPrice!;
          }).toList();
        }

        // Sort
        filteredData.sort((a, b) {
          switch (filters.sortBy.field) {
            case 'created_at':
              final aDate = DateTime.parse(a['created_at'] as String);
              final bDate = DateTime.parse(b['created_at'] as String);
              return filters.sortBy.ascending 
                  ? aDate.compareTo(bDate) 
                  : bDate.compareTo(aDate);
            case 'price':
              final aPrice = (a['price'] as num?) ?? 0;
              final bPrice = (b['price'] as num?) ?? 0;
              return filters.sortBy.ascending 
                  ? aPrice.compareTo(bPrice) 
                  : bPrice.compareTo(aPrice);
            default:
              return 0;
          }
        });

        // Pagination (client-side for stream)
        final offset = (filters.page - 1) * filters.limit;
        final paginatedData = filteredData.skip(offset).take(filters.limit).toList();

        // Enrich with farmer data and images (fetch separately)
        final enrichedCrops = await Future.wait(
          paginatedData.map((json) async {
            try {
              // Fetch crop images
              final imagesResponse = await _supabase
                  .from('crop_images')
                  .select('image_url')
                  .eq('crop_id', json['id']);
              
              final imageUrls = (imagesResponse as List)
                  .map((img) => img['image_url'] as String)
                  .toList();

              // Fetch farmer profile
              final farmerResponse = await _supabase
                  .from('profiles')
                  .select('name, phone')
                  .eq('id', json['farmer_id'])
                  .maybeSingle();

              return Crop.fromJson({
                ...json,
                'image_urls': imageUrls,
                'farmer_name': farmerResponse?['name'],
                'farmer_phone': farmerResponse?['phone'],
              });
            } catch (e) {
              // If enrichment fails, return crop with basic data
              print('⚠️ Failed to enrich crop ${json['id']}: $e');
              return Crop.fromJson({...json, 'image_urls': <String>[]});
            }
          }),
        );

        // 🟢 DIAGNOSTIC: Log final enriched count
        print('🟢 ENRICHMENT COMPLETE: Returning ${enrichedCrops.length} enriched crops to UI');
        
        return enrichedCrops;
      });
    } catch (e) {
      print('❌ ERROR in watchCrops: $e');
      throw Exception('Failed to watch crops: ${e.toString()}');
    }
  }

  @override
  Stream<List<Crop>> watchCropsByFarmer(String farmerId) {
    try {
      // Subscribe to crops for specific farmer
      return _supabase
          .from('crops')
          .stream(primaryKey: ['id'])
          .eq('farmer_id', farmerId)
          .order('created_at', ascending: false)
          .asyncMap((data) async {
            // Enrich with images
            final enrichedCrops = await Future.wait(
              data.map((json) async {
                try {
                  final imagesResponse = await _supabase
                      .from('crop_images')
                      .select('image_url')
                      .eq('crop_id', json['id']);
                  
                  final imageUrls = (imagesResponse as List)
                      .map((img) => img['image_url'] as String)
                      .toList();

                  return Crop.fromJson({
                    ...json,
                    'image_urls': imageUrls,
                  });
                } catch (e) {
                  return Crop.fromJson({...json, 'image_urls': <String>[]});
                }
              }),
            );
            return enrichedCrops;
          });
    } catch (e) {
      throw Exception('Failed to watch farmer crops: ${e.toString()}');
    }
  }

  @override
  Stream<Map<String, int>> watchCategoryCounts() {
    try {
      // Subscribe to crops table, compute counts on each change
      return _supabase
          .from('crops')
          .stream(primaryKey: ['id'])
          .eq('status', 'available')
          .map((data) {
            // Count by category
            final counts = <String, int>{};
            for (final json in data) {
              final category = json['category'] as String?;
              if (category != null) {
                counts[category] = (counts[category] ?? 0) + 1;
              }
            }
            return counts;
          });
    } catch (e) {
      throw Exception('Failed to watch category counts: ${e.toString()}');
    }
  }
}
