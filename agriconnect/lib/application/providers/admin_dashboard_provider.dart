import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/admin_stats.dart';
import '../../domain/entities/user.dart' as domain;
import '../../domain/entities/crop.dart';
import '../../infrastructure/repositories/admin_repository.dart';
import '../../infrastructure/repositories/notification_repository_impl.dart';
import 'app_providers.dart';

part 'admin_dashboard_provider.g.dart';

/// Provider for the admin repository
@riverpod
AdminRepository adminRepository(AdminRepositoryRef ref) {
  final notificationRepo = ref.read(notificationRepositoryProvider) as NotificationRepositoryImpl;
  return AdminRepository(Supabase.instance.client, notificationRepo);
}

/// Provider for admin dashboard statistics
@riverpod
class AdminDashboardStats extends _$AdminDashboardStats {
  @override
  Future<AdminStats> build() async {
    final repo = ref.read(adminRepositoryProvider);
    return await repo.getDashboardStats();
  }

  /// Refresh dashboard stats
  Future<void> refresh() async {
    ref.invalidateSelf();
  }
}

/// Provider for all users (admin view)
@riverpod
class AdminUsers extends _$AdminUsers {
  @override
  Future<List<domain.User>> build({int offset = 0, int limit = 50}) async {
    final repo = ref.read(adminRepositoryProvider);
    return await repo.getAllUsers(offset: offset, limit: limit);
  }

  /// Refresh users list
  Future<void> refresh() async {
    ref.invalidateSelf();
  }
}

/// Provider for total users count
@riverpod
Future<int> adminUsersCount(AdminUsersCountRef ref) async {
  final repo = ref.read(adminRepositoryProvider);
  return await repo.getUsersCount();
}

/// Provider for all listings (admin view) with server-side filtering
@riverpod
class AdminListings extends _$AdminListings {
  @override
  Future<List<Crop>> build({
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
  }) async {
    final repo = ref.read(adminRepositoryProvider);
    return await repo.getAllListings(
      offset: offset,
      limit: limit,
      status: status,
      searchQuery: searchQuery,
      category: category,
      county: county,
      minPrice: minPrice,
      maxPrice: maxPrice,
      createdAfter: createdAfter,
      createdBefore: createdBefore,
      sortBy: sortBy,
    );
  }

  /// Remove a listing (with optimistic updates and rollback)
  Future<void> removeListing({
    required String listingId,
    required String adminId,
    required String reason,
  }) async {
    // PHASE 4: Optimistic update - remove from UI immediately
    final originalState = state;
    
    if (state.hasValue) {
      final currentListings = state.value!;
      final updatedListings = currentListings.where((crop) => crop.id != listingId).toList();
      state = AsyncValue.data(updatedListings);
    }
    
    try {
      // Confirm deletion with server
      final repo = ref.read(adminRepositoryProvider);
      await repo.removeListing(
        listingId: listingId,
        adminId: adminId,
        reason: reason,
      );
      
      // FIX: Invalidate all crop-related providers to trigger UI refresh
      // StreamProviders don't auto-update from DB changes - need manual invalidation
      // This follows the same pattern as messages (see chat_screen.dart line 189)
      print('🔵 ADMIN DELETE: Invalidating all crop-related providers for listing $listingId');
      ref.invalidate(cropsStreamProvider);
      ref.invalidate(mycropsStreamProvider);
      ref.invalidate(categoryCountsStreamProvider);
      ref.invalidate(cropProvider(listingId));
      
      // Also refresh admin panel's own data
      ref.invalidateSelf();
      print('🔵 ADMIN DELETE: Provider invalidation complete');
      
    } catch (e) {
      // ROLLBACK: Restore original state on error
      state = originalState;
      rethrow; // Let UI handle error display
    }
  }

  /// Feature a listing
  Future<void> featureListing({
    required String listingId,
    required String adminId,
  }) async {
    final repo = ref.read(adminRepositoryProvider);
    await repo.featureListing(
      listingId: listingId,
      adminId: adminId,
    );
    
    // Invalidate providers to refresh UI
    ref.invalidate(cropsStreamProvider);
    ref.invalidate(cropProvider(listingId));
    ref.invalidateSelf();
  }

  /// Bulk remove listings (with optimistic updates and rollback)
  Future<void> bulkRemoveListings({
    required List<String> listingIds,
    required String adminId,
    required String reason,
  }) async {
    // PHASE 4: Optimistic update - remove all from UI immediately
    final originalState = state;
    
    if (state.hasValue) {
      final currentListings = state.value!;
      final updatedListings = currentListings
          .where((crop) => !listingIds.contains(crop.id))
          .toList();
      state = AsyncValue.data(updatedListings);
    }
    
    try {
      // Confirm deletion with server
      final repo = ref.read(adminRepositoryProvider);
      await repo.bulkRemoveListings(
        listingIds: listingIds,
        adminId: adminId,
        reason: reason,
      );
      
      // FIX: Invalidate all crop-related providers to trigger UI refresh
      ref.invalidate(cropsStreamProvider);
      ref.invalidate(mycropsStreamProvider);
      ref.invalidate(categoryCountsStreamProvider);
      for (final id in listingIds) {
        ref.invalidate(cropProvider(id));
      }
      ref.invalidateSelf();
      
    } catch (e) {
      // ROLLBACK: Restore original state on error
      state = originalState;
      rethrow;
    }
  }

  /// Bulk feature listings
  Future<void> bulkFeatureListings({
    required List<String> listingIds,
    required String adminId,
  }) async {
    final repo = ref.read(adminRepositoryProvider);
    await repo.bulkFeatureListings(
      listingIds: listingIds,
      adminId: adminId,
    );
    
    // Invalidate providers to refresh UI
    ref.invalidate(cropsStreamProvider);
    for (final id in listingIds) {
      ref.invalidate(cropProvider(id));
    }
    ref.invalidateSelf();
  }

  /// Bulk change status
  Future<void> bulkChangeStatus({
    required List<String> listingIds,
    required String status,
    required String adminId,
  }) async {
    final repo = ref.read(adminRepositoryProvider);
    await repo.bulkChangeStatus(
      listingIds: listingIds,
      status: status,
      adminId: adminId,
    );
    
    // Invalidate providers to refresh UI
    ref.invalidate(cropsStreamProvider);
    ref.invalidate(mycropsStreamProvider);
    ref.invalidate(categoryCountsStreamProvider);
    for (final id in listingIds) {
      ref.invalidate(cropProvider(id));
    }
    ref.invalidateSelf();
  }

  /// Refresh listings list
  Future<void> refresh() async {
    ref.invalidateSelf();
  }
}

/// Provider for total listings count with filters
@riverpod
Future<int> adminListingsCount(
  AdminListingsCountRef ref, {
  String? status,
  String? searchQuery,
  String? category,
  String? county,
  double? minPrice,
  double? maxPrice,
  DateTime? createdAfter,
  DateTime? createdBefore,
}) async {
  final repo = ref.read(adminRepositoryProvider);
  return await repo.getListingsCount(
    status: status,
    searchQuery: searchQuery,
    category: category,
    county: county,
    minPrice: minPrice,
    maxPrice: maxPrice,
    createdAfter: createdAfter,
    createdBefore: createdBefore,
  );
}

/// Provider for admin analytics
@riverpod
class AdminAnalyticsData extends _$AdminAnalyticsData {
  @override
  Future<AdminAnalytics> build({int days = 7}) async {
    final repo = ref.read(adminRepositoryProvider);
    return await repo.getAnalytics(days);
  }

  /// Change time period
  Future<void> changePeriod(int days) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(adminRepositoryProvider);
      return await repo.getAnalytics(days);
    });
  }
}
