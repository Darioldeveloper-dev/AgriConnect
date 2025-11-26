import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/admin_stats.dart';
import '../../domain/entities/user.dart' as domain;
import '../../domain/entities/crop.dart';
import '../../domain/entities/notification.dart';
import 'notification_repository_impl.dart';

class AdminRepository {
  final SupabaseClient _client;
  final NotificationRepositoryImpl? _notificationRepo;

  AdminRepository(this._client, [this._notificationRepo]);

  /// Get dashboard statistics
  Future<AdminStats> getDashboardStats() async {
    try {
      final now = DateTime.now();
      final thirtyDaysAgo = now.subtract(const Duration(days: 30));
      final sevenDaysAgo = now.subtract(const Duration(days: 7));
      final twentyFourHoursAgo = now.subtract(const Duration(hours: 24));

      final usersResponse = await _client.from('profiles').select('id, created_at');
      final users = usersResponse as List;
      final totalUsers = users.length;
      final newUsers30d = users.where((u) {
        final createdAt = DateTime.parse(u['created_at'] as String);
        return createdAt.isAfter(thirtyDaysAgo);
      }).length;

      final cropsResponse = await _client
          .from('crops')
          .select('id, status, created_at');
      final crops = cropsResponse as List;
      final activeListings = crops.where((c) => c['status'] == 'available').length;
      final newListings7d = crops.where((c) {
        final createdAt = DateTime.parse(c['created_at'] as String);
        return createdAt.isAfter(sevenDaysAgo);
      }).length;

      // Try to get reports count
      int pendingReports = 0;
      int reports24h = 0;
      try {
        final reportsResponse = await _client
            .from('reports')
            .select('id, status, created_at');
        final reports = reportsResponse as List;
        pendingReports = reports.where((r) => r['status'] == 'pending').length;
        reports24h = reports.where((r) {
          final createdAt = DateTime.parse(r['created_at'] as String);
          return createdAt.isAfter(twentyFourHoursAgo);
        }).length;
      } catch (e) {
        // Reports table might not exist yet
        pendingReports = 0;
        reports24h = 0;
      }

      int totalActions = 0;
      try {
        final actionsResponse = await _client.from('user_actions').select('id');
        totalActions = (actionsResponse as List).length;
      } catch (e) {
        // user_actions table might not exist yet
        totalActions = 0;
      }

      return AdminStats(
        totalUsers: totalUsers,
        newUsers30d: newUsers30d,
        activeListings: activeListings,
        newListings7d: newListings7d,
        pendingReports: pendingReports,
        reports24h: reports24h,
        totalActions: totalActions,
      );
    } catch (e) {
      throw Exception('Failed to calculate stats: $e');
    }
  }

  /// Get all users with pagination
  Future<List<domain.User>> getAllUsers({int offset = 0, int limit = 50}) async {
    try {
      final response = await _client
          .from('profiles')
          .select('id, email, name, role, phone, bio, avatar_url, location_county, location_subcounty, phone_public, created_at, updated_at')
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1)
          .timeout(const Duration(seconds: 10)); // Add timeout to prevent infinite waiting

      return (response as List)
          .map((json) => domain.User.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('Failed to fetch users: $e');
    }
  }

  /// Get total users count
  Future<int> getUsersCount() async {
    try {
      final response = await _client
          .from('profiles')
          .select('id')
          .count(CountOption.exact);
      return response.count;
    } catch (e) {
      throw Exception('Failed to fetch users count: $e');
    }
  }

  /// Get all listings with pagination and server-side filtering
  Future<List<Crop>> getAllListings({
    int offset = 0,
    int limit = 50,
    String? status,
    String? searchQuery,
    String? category,
    String? county,
    double? minPrice,
    double? maxPrice,
    DateTime? createdAfter,
    DateTime? createdBefore,
    String? sortBy,
    bool sortAscending = false,
  }) async {
    try {
      var query = _client
          .from('crops')
          .select('''
            *,
            crop_images(image_url),
            farmer:profiles!farmer_id(*)
          ''');

      // Apply filters
      if (status != null && status != 'all') {
        query = query.eq('status', status);
      }

      if (searchQuery != null && searchQuery.isNotEmpty) {
        query = query.or('crop_name.ilike.%$searchQuery%,description.ilike.%$searchQuery%');
      }

      if (category != null && category.isNotEmpty) {
        query = query.eq('category', category);
      }

      if (county != null && county.isNotEmpty) {
        query = query.eq('location_county', county);
      }

      if (minPrice != null) {
        query = query.gte('price', minPrice);
      }

      if (maxPrice != null) {
        query = query.lte('price', maxPrice);
      }

      if (createdAfter != null) {
        query = query.gte('created_at', createdAfter.toIso8601String());
      }

      if (createdBefore != null) {
        query = query.lte('created_at', createdBefore.toIso8601String());
      }

      // Apply sorting
      final sortField = _getSortField(sortBy ?? 'date_desc');
      final sortAsc = _getSortAscending(sortBy ?? 'date_desc');
      var orderedQuery = query.order(sortField, ascending: sortAsc);

      // Apply pagination
      final response = await orderedQuery
          .range(offset, offset + limit - 1)
          .timeout(const Duration(seconds: 10));

      return (response as List).map((json) {
        final data = json as Map<String, dynamic>;
        
        // Extract image URLs from crop_images join
        final imageUrls = (data['crop_images'] as List?)
            ?.map((img) => img['image_url'] as String)
            .toList();
        
        // Add imageUrls to data
        if (imageUrls != null && imageUrls.isNotEmpty) {
          data['image_urls'] = imageUrls;
        }
        
        // Extract farmer data from profiles join
        final farmer = data['farmer'] as Map<String, dynamic>?;
        if (farmer != null) {
          data['farmer_name'] = farmer['name'];
          data['farmer_phone'] = farmer['phone'];
          data['farmer_avatar_url'] = farmer['avatar_url'];
        }
        
        return Crop.fromJson(data);
      }).toList();
    } catch (e) {
      throw Exception('Failed to fetch listings: $e');
    }
  }

  /// Get sort field from sort option
  String _getSortField(String sortBy) {
    switch (sortBy) {
      case 'date_desc':
      case 'date_asc':
        return 'created_at';
      case 'price_high':
      case 'price_low':
        return 'price';
      case 'views_high':
      case 'views_low':
        return 'view_count';
      case 'name_asc':
        return 'crop_name';
      default:
        return 'created_at';
    }
  }

  /// Get sort direction from sort option
  bool _getSortAscending(String sortBy) {
    switch (sortBy) {
      case 'date_asc':
      case 'price_low':
      case 'views_low':
      case 'name_asc':
        return true;
      default:
        return false;
    }
  }

  /// Get total listings count with filters
  Future<int> getListingsCount({
    String? status,
    String? searchQuery,
    String? category,
    String? county,
    double? minPrice,
    double? maxPrice,
    DateTime? createdAfter,
    DateTime? createdBefore,
  }) async {
    try {
      var query = _client.from('crops').select('id');

      // Apply same filters as getAllListings
      if (status != null && status != 'all') {
        query = query.eq('status', status);
      }

      if (searchQuery != null && searchQuery.isNotEmpty) {
        query = query.or('crop_name.ilike.%$searchQuery%,description.ilike.%$searchQuery%');
      }

      if (category != null && category.isNotEmpty) {
        query = query.eq('category', category);
      }

      if (county != null && county.isNotEmpty) {
        query = query.eq('location_county', county);
      }

      if (minPrice != null) {
        query = query.gte('price', minPrice);
      }

      if (maxPrice != null) {
        query = query.lte('price', maxPrice);
      }

      if (createdAfter != null) {
        query = query.gte('created_at', createdAfter.toIso8601String());
      }

      if (createdBefore != null) {
        query = query.lte('created_at', createdBefore.toIso8601String());
      }

      final response = await query.count(CountOption.exact);
      return response.count;
    } catch (e) {
      throw Exception('Failed to fetch listings count: $e');
    }
  }

  /// Bulk remove listings
  Future<void> bulkRemoveListings({
    required List<String> listingIds,
    required String adminId,
    required String reason,
  }) async {
    try {
      // Get all listing details for notifications BEFORE deleting
      final cropsResponse = await _client
          .from('crops')
          .select('id, farmer_id, crop_name')
          .inFilter('id', listingIds);

      final crops = cropsResponse as List;

      // Log actions and send notifications BEFORE deleting
      for (final crop in crops) {
        final listingId = crop['id'] as String;
        final farmerId = crop['farmer_id'] as String;
        final cropName = crop['crop_name'] as String;

        // Try to log the action
        try {
          await _client.from('user_actions').insert({
            'user_id': farmerId,
            'action_type': 'listing_removed',
            'reason': reason,
            'performed_by': adminId,
            'metadata': {
              'listing_id': listingId,
              'crop_name': cropName,
              'bulk': true,
            },
          });
        } catch (e) {
          print('Warning: Failed to log listing removal: $e');
        }

        // Send notification
        if (_notificationRepo != null) {
          try {
            await _notificationRepo!.createListingRemovedNotification(
              userId: farmerId,
              cropId: listingId,
              cropName: cropName,
              reason: reason,
            );
          } catch (e) {
            print('Warning: Failed to send listing removal notification: $e');
          }
        }
      }

      // Now ACTUALLY DELETE all listings from database
      await _client
          .from('crops')
          .delete()
          .inFilter('id', listingIds);

      print('Successfully deleted ${listingIds.length} listings');
    } catch (e) {
      throw Exception('Failed to bulk remove listings: $e');
    }
  }

  /// Bulk feature listings
  Future<void> bulkFeatureListings({
    required List<String> listingIds,
    required String adminId,
  }) async {
    try {
      for (final listingId in listingIds) {
        await featureListing(listingId: listingId, adminId: adminId);
      }
    } catch (e) {
      throw Exception('Failed to bulk feature listings: $e');
    }
  }

  /// Bulk change listing status
  Future<void> bulkChangeStatus({
    required List<String> listingIds,
    required String status,
    required String adminId,
  }) async {
    try {
      await _client
          .from('crops')
          .update({'status': status})
          .inFilter('id', listingIds);

      // Log actions
      for (final listingId in listingIds) {
        try {
          await _client.from('user_actions').insert({
            'user_id': listingId,
            'action_type': 'status_changed',
            'performed_by': adminId,
            'metadata': {'listing_id': listingId, 'new_status': status, 'bulk': true},
          });
        } catch (e) {
          // Ignore if user_actions table doesn't exist
        }
      }
    } catch (e) {
      throw Exception('Failed to bulk change status: $e');
    }
  }

  /// Remove a listing
  Future<void> removeListing({
    required String listingId,
    required String adminId,
    required String reason,
  }) async {
    try {
      // Get the listing details BEFORE deleting
      final cropResponse = await _client
          .from('crops')
          .select('farmer_id, crop_name')
          .eq('id', listingId)
          .single();

      final farmerId = cropResponse['farmer_id'] as String;
      final cropName = cropResponse['crop_name'] as String;

      // Try to log the action BEFORE deleting
      try {
        await _client.from('user_actions').insert({
          'user_id': farmerId,
          'action_type': 'listing_removed',
          'reason': reason,
          'performed_by': adminId,
          'metadata': {
            'listing_id': listingId,
            'crop_name': cropName,
          },
        });
      } catch (e) {
        print('Warning: Failed to log listing removal: $e');
      }

      // Send notification to listing owner BEFORE deleting
      if (_notificationRepo != null) {
        try {
          await _notificationRepo!.createListingRemovedNotification(
            userId: farmerId,
            cropId: listingId,
            cropName: cropName,
            reason: reason,
          );
        } catch (e) {
          print('Warning: Failed to send listing removal notification: $e');
        }
      }

      // Now ACTUALLY DELETE the listing from database
      print('Attempting to delete crop with ID: $listingId');
      final deleteResponse = await _client
          .from('crops')
          .delete()
          .eq('id', listingId);

      print('Delete response: $deleteResponse');
      print('Successfully deleted listing: $listingId');
    } catch (e) {
      throw Exception('Failed to remove listing: $e');
    }
  }

  /// Feature a listing
  Future<void> featureListing({
    required String listingId,
    required String adminId,
  }) async {
    try {
      // Update listing to featured (if field exists)
      try {
        await _client
            .from('crops')
            .update({'is_featured': true})
            .eq('id', listingId);
      } catch (e) {
        // is_featured field might not exist
      }

      // Try to log the action
      try {
        await _client.from('user_actions').insert({
          'user_id': listingId,
          'action_type': 'listing_featured',
          'reason': 'Admin featured this listing',
          'performed_by': adminId,
          'metadata': {'listing_id': listingId},
        });
      } catch (e) {
        // Ignore if table doesn't exist
      }
    } catch (e) {
      throw Exception('Failed to feature listing: $e');
    }
  }

  /// Get analytics data for charts
  Future<AdminAnalytics> getAnalytics(int days) async {
    try {
      final now = DateTime.now();
      final startDate = now.subtract(Duration(days: days));

      // Get user registrations by day
      final usersResponse = await _client
          .from('profiles')
          .select('created_at')
          .gte('created_at', startDate.toIso8601String());

      final usersByDay = <DateTime, int>{};
      for (final user in usersResponse as List) {
        final date = DateTime.parse(user['created_at'] as String);
        final dayKey = DateTime(date.year, date.month, date.day);
        usersByDay[dayKey] = (usersByDay[dayKey] ?? 0) + 1;
      }

      // Get listings created by day
      final cropsResponse = await _client
          .from('crops')
          .select('created_at')
          .gte('created_at', startDate.toIso8601String());

      final cropsByDay = <DateTime, int>{};
      for (final crop in cropsResponse as List) {
        final date = DateTime.parse(crop['created_at'] as String);
        final dayKey = DateTime(date.year, date.month, date.day);
        cropsByDay[dayKey] = (cropsByDay[dayKey] ?? 0) + 1;
      }

      return AdminAnalytics(
        userRegistrations: usersByDay.entries
            .map((e) => DailyMetric(date: e.key, count: e.value))
            .toList()
          ..sort((a, b) => a.date.compareTo(b.date)),
        listingsCreated: cropsByDay.entries
            .map((e) => DailyMetric(date: e.key, count: e.value))
            .toList()
          ..sort((a, b) => a.date.compareTo(b.date)),
        topCategories: [], // TODO: Implement category aggregation
        topFarmers: [], // TODO: Implement farmer ranking
      );
    } catch (e) {
      throw Exception('Failed to fetch analytics: $e');
    }
  }

  /// Get admin settings
  /// Returns settings from the admin_settings table (single row with id='default')
  Future<Map<String, dynamic>> getSettings() async {
    try {
      final response = await _client
          .from('admin_settings')
          .select()
          .eq('id', 'default')
          .maybeSingle()
          .timeout(const Duration(seconds: 10));

      // If no settings exist, return defaults
      if (response == null) {
        return {
          'id': 'default',
          'listing_expiry_days': 30,
          'max_images': 5,
          'enable_scam_reports': true,
          'enable_quality_reports': true,
          'enable_pricing_reports': true,
          'enable_other_reports': true,
        };
      }

      return response as Map<String, dynamic>;
    } catch (e) {
      // If table doesn't exist yet, return defaults
      return {
        'id': 'default',
        'listing_expiry_days': 30,
        'max_images': 5,
        'enable_scam_reports': true,
        'enable_quality_reports': true,
        'enable_pricing_reports': true,
        'enable_other_reports': true,
      };
    }
  }

  /// Update admin settings
  /// Updates or inserts the default settings row
  Future<void> updateSettings(Map<String, dynamic> settings) async {
    try {
      // Ensure id is 'default'
      settings['id'] = 'default';
      settings['updated_at'] = DateTime.now().toIso8601String();

      await _client
          .from('admin_settings')
          .upsert(settings)
          .timeout(const Duration(seconds: 10));
    } catch (e) {
      throw Exception('Failed to update settings: $e');
    }
  }

  /// Resolve a report (mark as resolved)
  Future<void> resolveReport({
    required String reportId,
    required String adminId,
    String? notes,
  }) async {
    try {
      // Update report status
      await _client
          .from('reports')
          .update({
            'status': 'resolved',
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', reportId);

      // Log admin action
      await _client.from('admin_actions').insert({
        'admin_id': adminId,
        'action_type': 'resolve_report',
        'target_id': reportId,
        'reason': notes ?? 'Report resolved',
      });

      // Notify reporter
      final reportData = await _client
          .from('reports')
          .select('reporter_id')
          .eq('id', reportId)
          .single();

      if (_notificationRepo != null) {
        await _notificationRepo!.createNotification(
          userId: reportData['reporter_id'] as String,
          title: 'Report Resolved',
          body: 'Your report has been reviewed and resolved by our team.',
          type: NotificationType.reportOutcome,
        );
      }
    } catch (e) {
      throw Exception('Failed to resolve report: $e');
    }
  }

  /// Dismiss a report (mark as dismissed/invalid)
  Future<void> dismissReport({
    required String reportId,
    required String adminId,
    String? reason,
  }) async {
    try {
      // Update report status
      await _client
          .from('reports')
          .update({
            'status': 'dismissed',
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', reportId);

      // Log admin action
      await _client.from('admin_actions').insert({
        'admin_id': adminId,
        'action_type': 'dismiss_report',
        'target_id': reportId,
        'reason': reason ?? 'Report dismissed as invalid',
      });

      // Notify reporter
      final reportData = await _client
          .from('reports')
          .select('reporter_id')
          .eq('id', reportId)
          .single();

      if (_notificationRepo != null) {
        await _notificationRepo!.createNotification(
          userId: reportData['reporter_id'] as String,
          title: 'Report Dismissed',
          body: 'Thank you for your report. After review, we found no policy violations.',
          type: NotificationType.reportOutcome,
        );
      }
    } catch (e) {
      throw Exception('Failed to dismiss report: $e');
    }
  }

  /// Warn a user for policy violations
  Future<void> warnUser({
    required String userId,
    required String adminId,
    required String reason,
  }) async {
    try {
      // Log admin action
      await _client.from('admin_actions').insert({
        'admin_id': adminId,
        'action_type': 'warn_user',
        'target_id': userId,
        'reason': reason,
      });

      // Send warning notification
      if (_notificationRepo != null) {
        await _notificationRepo!.createNotification(
          userId: userId,
          title: '⚠️ Warning',
          body: 'You have received a warning from AgriConnect administration: $reason',
          type: NotificationType.adminWarning,
        );
      }
    } catch (e) {
      throw Exception('Failed to warn user: $e');
    }
  }

  /// Suspend a user temporarily
  Future<void> suspendUser({
    required String userId,
    required String adminId,
    required String reason,
    required DateTime until,
  }) async {
    try {
      // Update user status
      await _client
          .from('profiles')
          .update({
            'account_status': 'suspended',
            'suspended_until': until.toIso8601String(),
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', userId);

      // Log admin action
      await _client.from('admin_actions').insert({
        'admin_id': adminId,
        'action_type': 'suspend_user',
        'target_id': userId,
        'reason': '$reason (Until: ${until.toIso8601String()})',
      });

      // Send suspension notification
      if (_notificationRepo != null) {
        await _notificationRepo!.createNotification(
          userId: userId,
          title: '🚫 Account Suspended',
          body: 'Your account has been suspended until ${until.toLocal()}. Reason: $reason',
          type: NotificationType.adminSuspension,
        );
      }
    } catch (e) {
      throw Exception('Failed to suspend user: $e');
    }
  }

  /// Ban a user permanently
  Future<void> banUser({
    required String userId,
    required String adminId,
    required String reason,
  }) async {
    try {
      // Update user status
      await _client
          .from('profiles')
          .update({
            'account_status': 'banned',
            'banned_at': DateTime.now().toIso8601String(),
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', userId);

      // Log admin action
      await _client.from('admin_actions').insert({
        'admin_id': adminId,
        'action_type': 'ban_user',
        'target_id': userId,
        'reason': reason,
      });

      // Send ban notification
      if (_notificationRepo != null) {
        await _notificationRepo!.createNotification(
          userId: userId,
          title: '⛔ Account Banned',
          body: 'Your account has been permanently banned from AgriConnect. Reason: $reason',
          type: NotificationType.adminBan,
        );
      }
    } catch (e) {
      throw Exception('Failed to ban user: $e');
    }
  }
}
