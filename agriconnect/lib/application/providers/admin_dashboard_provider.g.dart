// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_dashboard_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$adminRepositoryHash() => r'41cd006a204b6691e2a150c93e2e60af86bef1f3';

/// Provider for the admin repository
///
/// Copied from [adminRepository].
@ProviderFor(adminRepository)
final adminRepositoryProvider = AutoDisposeProvider<AdminRepository>.internal(
  adminRepository,
  name: r'adminRepositoryProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$adminRepositoryHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef AdminRepositoryRef = AutoDisposeProviderRef<AdminRepository>;
String _$adminUsersCountHash() => r'2bf96bbfe3ec5d6fa445da0bbc60f632cb80d42a';

/// Provider for total users count
///
/// Copied from [adminUsersCount].
@ProviderFor(adminUsersCount)
final adminUsersCountProvider = AutoDisposeFutureProvider<int>.internal(
  adminUsersCount,
  name: r'adminUsersCountProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$adminUsersCountHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef AdminUsersCountRef = AutoDisposeFutureProviderRef<int>;
String _$adminListingsCountHash() =>
    r'bb59f03cd6c89012ae601209d108e9bdb189eb13';

/// Copied from Dart SDK
class _SystemHash {
  _SystemHash._();

  static int combine(int hash, int value) {
    // ignore: parameter_assignments
    hash = 0x1fffffff & (hash + value);
    // ignore: parameter_assignments
    hash = 0x1fffffff & (hash + ((0x0007ffff & hash) << 10));
    return hash ^ (hash >> 6);
  }

  static int finish(int hash) {
    // ignore: parameter_assignments
    hash = 0x1fffffff & (hash + ((0x03ffffff & hash) << 3));
    // ignore: parameter_assignments
    hash = hash ^ (hash >> 11);
    return 0x1fffffff & (hash + ((0x00003fff & hash) << 15));
  }
}

/// Provider for total listings count with filters
///
/// Copied from [adminListingsCount].
@ProviderFor(adminListingsCount)
const adminListingsCountProvider = AdminListingsCountFamily();

/// Provider for total listings count with filters
///
/// Copied from [adminListingsCount].
class AdminListingsCountFamily extends Family<AsyncValue<int>> {
  /// Provider for total listings count with filters
  ///
  /// Copied from [adminListingsCount].
  const AdminListingsCountFamily();

  /// Provider for total listings count with filters
  ///
  /// Copied from [adminListingsCount].
  AdminListingsCountProvider call({
    String? status,
    String? searchQuery,
    String? category,
    String? county,
    double? minPrice,
    double? maxPrice,
    DateTime? createdAfter,
    DateTime? createdBefore,
  }) {
    return AdminListingsCountProvider(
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

  @override
  AdminListingsCountProvider getProviderOverride(
    covariant AdminListingsCountProvider provider,
  ) {
    return call(
      status: provider.status,
      searchQuery: provider.searchQuery,
      category: provider.category,
      county: provider.county,
      minPrice: provider.minPrice,
      maxPrice: provider.maxPrice,
      createdAfter: provider.createdAfter,
      createdBefore: provider.createdBefore,
    );
  }

  static const Iterable<ProviderOrFamily>? _dependencies = null;

  @override
  Iterable<ProviderOrFamily>? get dependencies => _dependencies;

  static const Iterable<ProviderOrFamily>? _allTransitiveDependencies = null;

  @override
  Iterable<ProviderOrFamily>? get allTransitiveDependencies =>
      _allTransitiveDependencies;

  @override
  String? get name => r'adminListingsCountProvider';
}

/// Provider for total listings count with filters
///
/// Copied from [adminListingsCount].
class AdminListingsCountProvider extends AutoDisposeFutureProvider<int> {
  /// Provider for total listings count with filters
  ///
  /// Copied from [adminListingsCount].
  AdminListingsCountProvider({
    String? status,
    String? searchQuery,
    String? category,
    String? county,
    double? minPrice,
    double? maxPrice,
    DateTime? createdAfter,
    DateTime? createdBefore,
  }) : this._internal(
          (ref) => adminListingsCount(
            ref as AdminListingsCountRef,
            status: status,
            searchQuery: searchQuery,
            category: category,
            county: county,
            minPrice: minPrice,
            maxPrice: maxPrice,
            createdAfter: createdAfter,
            createdBefore: createdBefore,
          ),
          from: adminListingsCountProvider,
          name: r'adminListingsCountProvider',
          debugGetCreateSourceHash:
              const bool.fromEnvironment('dart.vm.product')
                  ? null
                  : _$adminListingsCountHash,
          dependencies: AdminListingsCountFamily._dependencies,
          allTransitiveDependencies:
              AdminListingsCountFamily._allTransitiveDependencies,
          status: status,
          searchQuery: searchQuery,
          category: category,
          county: county,
          minPrice: minPrice,
          maxPrice: maxPrice,
          createdAfter: createdAfter,
          createdBefore: createdBefore,
        );

  AdminListingsCountProvider._internal(
    super._createNotifier, {
    required super.name,
    required super.dependencies,
    required super.allTransitiveDependencies,
    required super.debugGetCreateSourceHash,
    required super.from,
    required this.status,
    required this.searchQuery,
    required this.category,
    required this.county,
    required this.minPrice,
    required this.maxPrice,
    required this.createdAfter,
    required this.createdBefore,
  }) : super.internal();

  final String? status;
  final String? searchQuery;
  final String? category;
  final String? county;
  final double? minPrice;
  final double? maxPrice;
  final DateTime? createdAfter;
  final DateTime? createdBefore;

  @override
  Override overrideWith(
    FutureOr<int> Function(AdminListingsCountRef provider) create,
  ) {
    return ProviderOverride(
      origin: this,
      override: AdminListingsCountProvider._internal(
        (ref) => create(ref as AdminListingsCountRef),
        from: from,
        name: null,
        dependencies: null,
        allTransitiveDependencies: null,
        debugGetCreateSourceHash: null,
        status: status,
        searchQuery: searchQuery,
        category: category,
        county: county,
        minPrice: minPrice,
        maxPrice: maxPrice,
        createdAfter: createdAfter,
        createdBefore: createdBefore,
      ),
    );
  }

  @override
  AutoDisposeFutureProviderElement<int> createElement() {
    return _AdminListingsCountProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is AdminListingsCountProvider &&
        other.status == status &&
        other.searchQuery == searchQuery &&
        other.category == category &&
        other.county == county &&
        other.minPrice == minPrice &&
        other.maxPrice == maxPrice &&
        other.createdAfter == createdAfter &&
        other.createdBefore == createdBefore;
  }

  @override
  int get hashCode {
    var hash = _SystemHash.combine(0, runtimeType.hashCode);
    hash = _SystemHash.combine(hash, status.hashCode);
    hash = _SystemHash.combine(hash, searchQuery.hashCode);
    hash = _SystemHash.combine(hash, category.hashCode);
    hash = _SystemHash.combine(hash, county.hashCode);
    hash = _SystemHash.combine(hash, minPrice.hashCode);
    hash = _SystemHash.combine(hash, maxPrice.hashCode);
    hash = _SystemHash.combine(hash, createdAfter.hashCode);
    hash = _SystemHash.combine(hash, createdBefore.hashCode);

    return _SystemHash.finish(hash);
  }
}

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
mixin AdminListingsCountRef on AutoDisposeFutureProviderRef<int> {
  /// The parameter `status` of this provider.
  String? get status;

  /// The parameter `searchQuery` of this provider.
  String? get searchQuery;

  /// The parameter `category` of this provider.
  String? get category;

  /// The parameter `county` of this provider.
  String? get county;

  /// The parameter `minPrice` of this provider.
  double? get minPrice;

  /// The parameter `maxPrice` of this provider.
  double? get maxPrice;

  /// The parameter `createdAfter` of this provider.
  DateTime? get createdAfter;

  /// The parameter `createdBefore` of this provider.
  DateTime? get createdBefore;
}

class _AdminListingsCountProviderElement
    extends AutoDisposeFutureProviderElement<int> with AdminListingsCountRef {
  _AdminListingsCountProviderElement(super.provider);

  @override
  String? get status => (origin as AdminListingsCountProvider).status;
  @override
  String? get searchQuery => (origin as AdminListingsCountProvider).searchQuery;
  @override
  String? get category => (origin as AdminListingsCountProvider).category;
  @override
  String? get county => (origin as AdminListingsCountProvider).county;
  @override
  double? get minPrice => (origin as AdminListingsCountProvider).minPrice;
  @override
  double? get maxPrice => (origin as AdminListingsCountProvider).maxPrice;
  @override
  DateTime? get createdAfter =>
      (origin as AdminListingsCountProvider).createdAfter;
  @override
  DateTime? get createdBefore =>
      (origin as AdminListingsCountProvider).createdBefore;
}

String _$adminDashboardStatsHash() =>
    r'5a6dd90a3f40679970c22971b02c0f2a4fac6543';

/// Provider for admin dashboard statistics
///
/// Copied from [AdminDashboardStats].
@ProviderFor(AdminDashboardStats)
final adminDashboardStatsProvider =
    AutoDisposeAsyncNotifierProvider<AdminDashboardStats, AdminStats>.internal(
  AdminDashboardStats.new,
  name: r'adminDashboardStatsProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$adminDashboardStatsHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$AdminDashboardStats = AutoDisposeAsyncNotifier<AdminStats>;
String _$adminUsersHash() => r'65d6762680b4212a01d0000e049b859f606e5a56';

abstract class _$AdminUsers
    extends BuildlessAutoDisposeAsyncNotifier<List<domain.User>> {
  late final int offset;
  late final int limit;

  FutureOr<List<domain.User>> build({
    int offset = 0,
    int limit = 50,
  });
}

/// Provider for all users (admin view)
///
/// Copied from [AdminUsers].
@ProviderFor(AdminUsers)
const adminUsersProvider = AdminUsersFamily();

/// Provider for all users (admin view)
///
/// Copied from [AdminUsers].
class AdminUsersFamily extends Family<AsyncValue<List<domain.User>>> {
  /// Provider for all users (admin view)
  ///
  /// Copied from [AdminUsers].
  const AdminUsersFamily();

  /// Provider for all users (admin view)
  ///
  /// Copied from [AdminUsers].
  AdminUsersProvider call({
    int offset = 0,
    int limit = 50,
  }) {
    return AdminUsersProvider(
      offset: offset,
      limit: limit,
    );
  }

  @override
  AdminUsersProvider getProviderOverride(
    covariant AdminUsersProvider provider,
  ) {
    return call(
      offset: provider.offset,
      limit: provider.limit,
    );
  }

  static const Iterable<ProviderOrFamily>? _dependencies = null;

  @override
  Iterable<ProviderOrFamily>? get dependencies => _dependencies;

  static const Iterable<ProviderOrFamily>? _allTransitiveDependencies = null;

  @override
  Iterable<ProviderOrFamily>? get allTransitiveDependencies =>
      _allTransitiveDependencies;

  @override
  String? get name => r'adminUsersProvider';
}

/// Provider for all users (admin view)
///
/// Copied from [AdminUsers].
class AdminUsersProvider extends AutoDisposeAsyncNotifierProviderImpl<
    AdminUsers, List<domain.User>> {
  /// Provider for all users (admin view)
  ///
  /// Copied from [AdminUsers].
  AdminUsersProvider({
    int offset = 0,
    int limit = 50,
  }) : this._internal(
          () => AdminUsers()
            ..offset = offset
            ..limit = limit,
          from: adminUsersProvider,
          name: r'adminUsersProvider',
          debugGetCreateSourceHash:
              const bool.fromEnvironment('dart.vm.product')
                  ? null
                  : _$adminUsersHash,
          dependencies: AdminUsersFamily._dependencies,
          allTransitiveDependencies:
              AdminUsersFamily._allTransitiveDependencies,
          offset: offset,
          limit: limit,
        );

  AdminUsersProvider._internal(
    super._createNotifier, {
    required super.name,
    required super.dependencies,
    required super.allTransitiveDependencies,
    required super.debugGetCreateSourceHash,
    required super.from,
    required this.offset,
    required this.limit,
  }) : super.internal();

  final int offset;
  final int limit;

  @override
  FutureOr<List<domain.User>> runNotifierBuild(
    covariant AdminUsers notifier,
  ) {
    return notifier.build(
      offset: offset,
      limit: limit,
    );
  }

  @override
  Override overrideWith(AdminUsers Function() create) {
    return ProviderOverride(
      origin: this,
      override: AdminUsersProvider._internal(
        () => create()
          ..offset = offset
          ..limit = limit,
        from: from,
        name: null,
        dependencies: null,
        allTransitiveDependencies: null,
        debugGetCreateSourceHash: null,
        offset: offset,
        limit: limit,
      ),
    );
  }

  @override
  AutoDisposeAsyncNotifierProviderElement<AdminUsers, List<domain.User>>
      createElement() {
    return _AdminUsersProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is AdminUsersProvider &&
        other.offset == offset &&
        other.limit == limit;
  }

  @override
  int get hashCode {
    var hash = _SystemHash.combine(0, runtimeType.hashCode);
    hash = _SystemHash.combine(hash, offset.hashCode);
    hash = _SystemHash.combine(hash, limit.hashCode);

    return _SystemHash.finish(hash);
  }
}

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
mixin AdminUsersRef on AutoDisposeAsyncNotifierProviderRef<List<domain.User>> {
  /// The parameter `offset` of this provider.
  int get offset;

  /// The parameter `limit` of this provider.
  int get limit;
}

class _AdminUsersProviderElement
    extends AutoDisposeAsyncNotifierProviderElement<AdminUsers,
        List<domain.User>> with AdminUsersRef {
  _AdminUsersProviderElement(super.provider);

  @override
  int get offset => (origin as AdminUsersProvider).offset;
  @override
  int get limit => (origin as AdminUsersProvider).limit;
}

String _$adminListingsHash() => r'bab6356c76d7553acd02d4241640cf20bc47cafa';

abstract class _$AdminListings
    extends BuildlessAutoDisposeAsyncNotifier<List<Crop>> {
  late final int offset;
  late final int limit;
  late final String? status;
  late final String? searchQuery;
  late final String? category;
  late final String? county;
  late final double? minPrice;
  late final double? maxPrice;
  late final DateTime? createdAfter;
  late final DateTime? createdBefore;
  late final String? sortBy;

  FutureOr<List<Crop>> build({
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
  });
}

/// Provider for all listings (admin view) with server-side filtering
///
/// Copied from [AdminListings].
@ProviderFor(AdminListings)
const adminListingsProvider = AdminListingsFamily();

/// Provider for all listings (admin view) with server-side filtering
///
/// Copied from [AdminListings].
class AdminListingsFamily extends Family<AsyncValue<List<Crop>>> {
  /// Provider for all listings (admin view) with server-side filtering
  ///
  /// Copied from [AdminListings].
  const AdminListingsFamily();

  /// Provider for all listings (admin view) with server-side filtering
  ///
  /// Copied from [AdminListings].
  AdminListingsProvider call({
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
  }) {
    return AdminListingsProvider(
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

  @override
  AdminListingsProvider getProviderOverride(
    covariant AdminListingsProvider provider,
  ) {
    return call(
      offset: provider.offset,
      limit: provider.limit,
      status: provider.status,
      searchQuery: provider.searchQuery,
      category: provider.category,
      county: provider.county,
      minPrice: provider.minPrice,
      maxPrice: provider.maxPrice,
      createdAfter: provider.createdAfter,
      createdBefore: provider.createdBefore,
      sortBy: provider.sortBy,
    );
  }

  static const Iterable<ProviderOrFamily>? _dependencies = null;

  @override
  Iterable<ProviderOrFamily>? get dependencies => _dependencies;

  static const Iterable<ProviderOrFamily>? _allTransitiveDependencies = null;

  @override
  Iterable<ProviderOrFamily>? get allTransitiveDependencies =>
      _allTransitiveDependencies;

  @override
  String? get name => r'adminListingsProvider';
}

/// Provider for all listings (admin view) with server-side filtering
///
/// Copied from [AdminListings].
class AdminListingsProvider
    extends AutoDisposeAsyncNotifierProviderImpl<AdminListings, List<Crop>> {
  /// Provider for all listings (admin view) with server-side filtering
  ///
  /// Copied from [AdminListings].
  AdminListingsProvider({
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
  }) : this._internal(
          () => AdminListings()
            ..offset = offset
            ..limit = limit
            ..status = status
            ..searchQuery = searchQuery
            ..category = category
            ..county = county
            ..minPrice = minPrice
            ..maxPrice = maxPrice
            ..createdAfter = createdAfter
            ..createdBefore = createdBefore
            ..sortBy = sortBy,
          from: adminListingsProvider,
          name: r'adminListingsProvider',
          debugGetCreateSourceHash:
              const bool.fromEnvironment('dart.vm.product')
                  ? null
                  : _$adminListingsHash,
          dependencies: AdminListingsFamily._dependencies,
          allTransitiveDependencies:
              AdminListingsFamily._allTransitiveDependencies,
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

  AdminListingsProvider._internal(
    super._createNotifier, {
    required super.name,
    required super.dependencies,
    required super.allTransitiveDependencies,
    required super.debugGetCreateSourceHash,
    required super.from,
    required this.offset,
    required this.limit,
    required this.status,
    required this.searchQuery,
    required this.category,
    required this.county,
    required this.minPrice,
    required this.maxPrice,
    required this.createdAfter,
    required this.createdBefore,
    required this.sortBy,
  }) : super.internal();

  final int offset;
  final int limit;
  final String? status;
  final String? searchQuery;
  final String? category;
  final String? county;
  final double? minPrice;
  final double? maxPrice;
  final DateTime? createdAfter;
  final DateTime? createdBefore;
  final String? sortBy;

  @override
  FutureOr<List<Crop>> runNotifierBuild(
    covariant AdminListings notifier,
  ) {
    return notifier.build(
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

  @override
  Override overrideWith(AdminListings Function() create) {
    return ProviderOverride(
      origin: this,
      override: AdminListingsProvider._internal(
        () => create()
          ..offset = offset
          ..limit = limit
          ..status = status
          ..searchQuery = searchQuery
          ..category = category
          ..county = county
          ..minPrice = minPrice
          ..maxPrice = maxPrice
          ..createdAfter = createdAfter
          ..createdBefore = createdBefore
          ..sortBy = sortBy,
        from: from,
        name: null,
        dependencies: null,
        allTransitiveDependencies: null,
        debugGetCreateSourceHash: null,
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
      ),
    );
  }

  @override
  AutoDisposeAsyncNotifierProviderElement<AdminListings, List<Crop>>
      createElement() {
    return _AdminListingsProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is AdminListingsProvider &&
        other.offset == offset &&
        other.limit == limit &&
        other.status == status &&
        other.searchQuery == searchQuery &&
        other.category == category &&
        other.county == county &&
        other.minPrice == minPrice &&
        other.maxPrice == maxPrice &&
        other.createdAfter == createdAfter &&
        other.createdBefore == createdBefore &&
        other.sortBy == sortBy;
  }

  @override
  int get hashCode {
    var hash = _SystemHash.combine(0, runtimeType.hashCode);
    hash = _SystemHash.combine(hash, offset.hashCode);
    hash = _SystemHash.combine(hash, limit.hashCode);
    hash = _SystemHash.combine(hash, status.hashCode);
    hash = _SystemHash.combine(hash, searchQuery.hashCode);
    hash = _SystemHash.combine(hash, category.hashCode);
    hash = _SystemHash.combine(hash, county.hashCode);
    hash = _SystemHash.combine(hash, minPrice.hashCode);
    hash = _SystemHash.combine(hash, maxPrice.hashCode);
    hash = _SystemHash.combine(hash, createdAfter.hashCode);
    hash = _SystemHash.combine(hash, createdBefore.hashCode);
    hash = _SystemHash.combine(hash, sortBy.hashCode);

    return _SystemHash.finish(hash);
  }
}

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
mixin AdminListingsRef on AutoDisposeAsyncNotifierProviderRef<List<Crop>> {
  /// The parameter `offset` of this provider.
  int get offset;

  /// The parameter `limit` of this provider.
  int get limit;

  /// The parameter `status` of this provider.
  String? get status;

  /// The parameter `searchQuery` of this provider.
  String? get searchQuery;

  /// The parameter `category` of this provider.
  String? get category;

  /// The parameter `county` of this provider.
  String? get county;

  /// The parameter `minPrice` of this provider.
  double? get minPrice;

  /// The parameter `maxPrice` of this provider.
  double? get maxPrice;

  /// The parameter `createdAfter` of this provider.
  DateTime? get createdAfter;

  /// The parameter `createdBefore` of this provider.
  DateTime? get createdBefore;

  /// The parameter `sortBy` of this provider.
  String? get sortBy;
}

class _AdminListingsProviderElement
    extends AutoDisposeAsyncNotifierProviderElement<AdminListings, List<Crop>>
    with AdminListingsRef {
  _AdminListingsProviderElement(super.provider);

  @override
  int get offset => (origin as AdminListingsProvider).offset;
  @override
  int get limit => (origin as AdminListingsProvider).limit;
  @override
  String? get status => (origin as AdminListingsProvider).status;
  @override
  String? get searchQuery => (origin as AdminListingsProvider).searchQuery;
  @override
  String? get category => (origin as AdminListingsProvider).category;
  @override
  String? get county => (origin as AdminListingsProvider).county;
  @override
  double? get minPrice => (origin as AdminListingsProvider).minPrice;
  @override
  double? get maxPrice => (origin as AdminListingsProvider).maxPrice;
  @override
  DateTime? get createdAfter => (origin as AdminListingsProvider).createdAfter;
  @override
  DateTime? get createdBefore =>
      (origin as AdminListingsProvider).createdBefore;
  @override
  String? get sortBy => (origin as AdminListingsProvider).sortBy;
}

String _$adminAnalyticsDataHash() =>
    r'86f3ad2a69e5577d9d069f941eb38ef537c9a0a5';

abstract class _$AdminAnalyticsData
    extends BuildlessAutoDisposeAsyncNotifier<AdminAnalytics> {
  late final int days;

  FutureOr<AdminAnalytics> build({
    int days = 7,
  });
}

/// Provider for admin analytics
///
/// Copied from [AdminAnalyticsData].
@ProviderFor(AdminAnalyticsData)
const adminAnalyticsDataProvider = AdminAnalyticsDataFamily();

/// Provider for admin analytics
///
/// Copied from [AdminAnalyticsData].
class AdminAnalyticsDataFamily extends Family<AsyncValue<AdminAnalytics>> {
  /// Provider for admin analytics
  ///
  /// Copied from [AdminAnalyticsData].
  const AdminAnalyticsDataFamily();

  /// Provider for admin analytics
  ///
  /// Copied from [AdminAnalyticsData].
  AdminAnalyticsDataProvider call({
    int days = 7,
  }) {
    return AdminAnalyticsDataProvider(
      days: days,
    );
  }

  @override
  AdminAnalyticsDataProvider getProviderOverride(
    covariant AdminAnalyticsDataProvider provider,
  ) {
    return call(
      days: provider.days,
    );
  }

  static const Iterable<ProviderOrFamily>? _dependencies = null;

  @override
  Iterable<ProviderOrFamily>? get dependencies => _dependencies;

  static const Iterable<ProviderOrFamily>? _allTransitiveDependencies = null;

  @override
  Iterable<ProviderOrFamily>? get allTransitiveDependencies =>
      _allTransitiveDependencies;

  @override
  String? get name => r'adminAnalyticsDataProvider';
}

/// Provider for admin analytics
///
/// Copied from [AdminAnalyticsData].
class AdminAnalyticsDataProvider extends AutoDisposeAsyncNotifierProviderImpl<
    AdminAnalyticsData, AdminAnalytics> {
  /// Provider for admin analytics
  ///
  /// Copied from [AdminAnalyticsData].
  AdminAnalyticsDataProvider({
    int days = 7,
  }) : this._internal(
          () => AdminAnalyticsData()..days = days,
          from: adminAnalyticsDataProvider,
          name: r'adminAnalyticsDataProvider',
          debugGetCreateSourceHash:
              const bool.fromEnvironment('dart.vm.product')
                  ? null
                  : _$adminAnalyticsDataHash,
          dependencies: AdminAnalyticsDataFamily._dependencies,
          allTransitiveDependencies:
              AdminAnalyticsDataFamily._allTransitiveDependencies,
          days: days,
        );

  AdminAnalyticsDataProvider._internal(
    super._createNotifier, {
    required super.name,
    required super.dependencies,
    required super.allTransitiveDependencies,
    required super.debugGetCreateSourceHash,
    required super.from,
    required this.days,
  }) : super.internal();

  final int days;

  @override
  FutureOr<AdminAnalytics> runNotifierBuild(
    covariant AdminAnalyticsData notifier,
  ) {
    return notifier.build(
      days: days,
    );
  }

  @override
  Override overrideWith(AdminAnalyticsData Function() create) {
    return ProviderOverride(
      origin: this,
      override: AdminAnalyticsDataProvider._internal(
        () => create()..days = days,
        from: from,
        name: null,
        dependencies: null,
        allTransitiveDependencies: null,
        debugGetCreateSourceHash: null,
        days: days,
      ),
    );
  }

  @override
  AutoDisposeAsyncNotifierProviderElement<AdminAnalyticsData, AdminAnalytics>
      createElement() {
    return _AdminAnalyticsDataProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is AdminAnalyticsDataProvider && other.days == days;
  }

  @override
  int get hashCode {
    var hash = _SystemHash.combine(0, runtimeType.hashCode);
    hash = _SystemHash.combine(hash, days.hashCode);

    return _SystemHash.finish(hash);
  }
}

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
mixin AdminAnalyticsDataRef
    on AutoDisposeAsyncNotifierProviderRef<AdminAnalytics> {
  /// The parameter `days` of this provider.
  int get days;
}

class _AdminAnalyticsDataProviderElement
    extends AutoDisposeAsyncNotifierProviderElement<AdminAnalyticsData,
        AdminAnalytics> with AdminAnalyticsDataRef {
  _AdminAnalyticsDataProviderElement(super.provider);

  @override
  int get days => (origin as AdminAnalyticsDataProvider).days;
}
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
