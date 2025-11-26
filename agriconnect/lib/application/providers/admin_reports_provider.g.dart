// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_reports_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$reportsRepositoryHash() => r'a9a9efbd4f010d2c7a451583c28e555730136454';

/// Provider for the reports repository
///
/// Copied from [reportsRepository].
@ProviderFor(reportsRepository)
final reportsRepositoryProvider =
    AutoDisposeProvider<ReportsRepository>.internal(
  reportsRepository,
  name: r'reportsRepositoryProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$reportsRepositoryHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef ReportsRepositoryRef = AutoDisposeProviderRef<ReportsRepository>;
String _$reportDetailHash() => r'706746be3e77e950b89a0b98377cb5d54665276e';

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

/// Provider for a single report
///
/// Copied from [reportDetail].
@ProviderFor(reportDetail)
const reportDetailProvider = ReportDetailFamily();

/// Provider for a single report
///
/// Copied from [reportDetail].
class ReportDetailFamily extends Family<AsyncValue<Report?>> {
  /// Provider for a single report
  ///
  /// Copied from [reportDetail].
  const ReportDetailFamily();

  /// Provider for a single report
  ///
  /// Copied from [reportDetail].
  ReportDetailProvider call(
    String reportId,
  ) {
    return ReportDetailProvider(
      reportId,
    );
  }

  @override
  ReportDetailProvider getProviderOverride(
    covariant ReportDetailProvider provider,
  ) {
    return call(
      provider.reportId,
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
  String? get name => r'reportDetailProvider';
}

/// Provider for a single report
///
/// Copied from [reportDetail].
class ReportDetailProvider extends AutoDisposeFutureProvider<Report?> {
  /// Provider for a single report
  ///
  /// Copied from [reportDetail].
  ReportDetailProvider(
    String reportId,
  ) : this._internal(
          (ref) => reportDetail(
            ref as ReportDetailRef,
            reportId,
          ),
          from: reportDetailProvider,
          name: r'reportDetailProvider',
          debugGetCreateSourceHash:
              const bool.fromEnvironment('dart.vm.product')
                  ? null
                  : _$reportDetailHash,
          dependencies: ReportDetailFamily._dependencies,
          allTransitiveDependencies:
              ReportDetailFamily._allTransitiveDependencies,
          reportId: reportId,
        );

  ReportDetailProvider._internal(
    super._createNotifier, {
    required super.name,
    required super.dependencies,
    required super.allTransitiveDependencies,
    required super.debugGetCreateSourceHash,
    required super.from,
    required this.reportId,
  }) : super.internal();

  final String reportId;

  @override
  Override overrideWith(
    FutureOr<Report?> Function(ReportDetailRef provider) create,
  ) {
    return ProviderOverride(
      origin: this,
      override: ReportDetailProvider._internal(
        (ref) => create(ref as ReportDetailRef),
        from: from,
        name: null,
        dependencies: null,
        allTransitiveDependencies: null,
        debugGetCreateSourceHash: null,
        reportId: reportId,
      ),
    );
  }

  @override
  AutoDisposeFutureProviderElement<Report?> createElement() {
    return _ReportDetailProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is ReportDetailProvider && other.reportId == reportId;
  }

  @override
  int get hashCode {
    var hash = _SystemHash.combine(0, runtimeType.hashCode);
    hash = _SystemHash.combine(hash, reportId.hashCode);

    return _SystemHash.finish(hash);
  }
}

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
mixin ReportDetailRef on AutoDisposeFutureProviderRef<Report?> {
  /// The parameter `reportId` of this provider.
  String get reportId;
}

class _ReportDetailProviderElement
    extends AutoDisposeFutureProviderElement<Report?> with ReportDetailRef {
  _ReportDetailProviderElement(super.provider);

  @override
  String get reportId => (origin as ReportDetailProvider).reportId;
}

String _$searchReportsHash() => r'6e5db9c474619e8feb393cf4047ac73455ceb12c';

/// Provider for searching reports
///
/// Copied from [searchReports].
@ProviderFor(searchReports)
const searchReportsProvider = SearchReportsFamily();

/// Provider for searching reports
///
/// Copied from [searchReports].
class SearchReportsFamily extends Family<AsyncValue<List<Report>>> {
  /// Provider for searching reports
  ///
  /// Copied from [searchReports].
  const SearchReportsFamily();

  /// Provider for searching reports
  ///
  /// Copied from [searchReports].
  SearchReportsProvider call(
    String query,
  ) {
    return SearchReportsProvider(
      query,
    );
  }

  @override
  SearchReportsProvider getProviderOverride(
    covariant SearchReportsProvider provider,
  ) {
    return call(
      provider.query,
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
  String? get name => r'searchReportsProvider';
}

/// Provider for searching reports
///
/// Copied from [searchReports].
class SearchReportsProvider extends AutoDisposeFutureProvider<List<Report>> {
  /// Provider for searching reports
  ///
  /// Copied from [searchReports].
  SearchReportsProvider(
    String query,
  ) : this._internal(
          (ref) => searchReports(
            ref as SearchReportsRef,
            query,
          ),
          from: searchReportsProvider,
          name: r'searchReportsProvider',
          debugGetCreateSourceHash:
              const bool.fromEnvironment('dart.vm.product')
                  ? null
                  : _$searchReportsHash,
          dependencies: SearchReportsFamily._dependencies,
          allTransitiveDependencies:
              SearchReportsFamily._allTransitiveDependencies,
          query: query,
        );

  SearchReportsProvider._internal(
    super._createNotifier, {
    required super.name,
    required super.dependencies,
    required super.allTransitiveDependencies,
    required super.debugGetCreateSourceHash,
    required super.from,
    required this.query,
  }) : super.internal();

  final String query;

  @override
  Override overrideWith(
    FutureOr<List<Report>> Function(SearchReportsRef provider) create,
  ) {
    return ProviderOverride(
      origin: this,
      override: SearchReportsProvider._internal(
        (ref) => create(ref as SearchReportsRef),
        from: from,
        name: null,
        dependencies: null,
        allTransitiveDependencies: null,
        debugGetCreateSourceHash: null,
        query: query,
      ),
    );
  }

  @override
  AutoDisposeFutureProviderElement<List<Report>> createElement() {
    return _SearchReportsProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is SearchReportsProvider && other.query == query;
  }

  @override
  int get hashCode {
    var hash = _SystemHash.combine(0, runtimeType.hashCode);
    hash = _SystemHash.combine(hash, query.hashCode);

    return _SystemHash.finish(hash);
  }
}

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
mixin SearchReportsRef on AutoDisposeFutureProviderRef<List<Report>> {
  /// The parameter `query` of this provider.
  String get query;
}

class _SearchReportsProviderElement
    extends AutoDisposeFutureProviderElement<List<Report>>
    with SearchReportsRef {
  _SearchReportsProviderElement(super.provider);

  @override
  String get query => (origin as SearchReportsProvider).query;
}

String _$adminReportsHash() => r'2e6684ced949ee2f0791037ab8724740384a92dd';

abstract class _$AdminReports
    extends BuildlessAutoDisposeAsyncNotifier<List<Report>> {
  late final String status;

  FutureOr<List<Report>> build({
    String status = 'all',
  });
}

/// Provider for fetching reports with optional status filter
///
/// Copied from [AdminReports].
@ProviderFor(AdminReports)
const adminReportsProvider = AdminReportsFamily();

/// Provider for fetching reports with optional status filter
///
/// Copied from [AdminReports].
class AdminReportsFamily extends Family<AsyncValue<List<Report>>> {
  /// Provider for fetching reports with optional status filter
  ///
  /// Copied from [AdminReports].
  const AdminReportsFamily();

  /// Provider for fetching reports with optional status filter
  ///
  /// Copied from [AdminReports].
  AdminReportsProvider call({
    String status = 'all',
  }) {
    return AdminReportsProvider(
      status: status,
    );
  }

  @override
  AdminReportsProvider getProviderOverride(
    covariant AdminReportsProvider provider,
  ) {
    return call(
      status: provider.status,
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
  String? get name => r'adminReportsProvider';
}

/// Provider for fetching reports with optional status filter
///
/// Copied from [AdminReports].
class AdminReportsProvider
    extends AutoDisposeAsyncNotifierProviderImpl<AdminReports, List<Report>> {
  /// Provider for fetching reports with optional status filter
  ///
  /// Copied from [AdminReports].
  AdminReportsProvider({
    String status = 'all',
  }) : this._internal(
          () => AdminReports()..status = status,
          from: adminReportsProvider,
          name: r'adminReportsProvider',
          debugGetCreateSourceHash:
              const bool.fromEnvironment('dart.vm.product')
                  ? null
                  : _$adminReportsHash,
          dependencies: AdminReportsFamily._dependencies,
          allTransitiveDependencies:
              AdminReportsFamily._allTransitiveDependencies,
          status: status,
        );

  AdminReportsProvider._internal(
    super._createNotifier, {
    required super.name,
    required super.dependencies,
    required super.allTransitiveDependencies,
    required super.debugGetCreateSourceHash,
    required super.from,
    required this.status,
  }) : super.internal();

  final String status;

  @override
  FutureOr<List<Report>> runNotifierBuild(
    covariant AdminReports notifier,
  ) {
    return notifier.build(
      status: status,
    );
  }

  @override
  Override overrideWith(AdminReports Function() create) {
    return ProviderOverride(
      origin: this,
      override: AdminReportsProvider._internal(
        () => create()..status = status,
        from: from,
        name: null,
        dependencies: null,
        allTransitiveDependencies: null,
        debugGetCreateSourceHash: null,
        status: status,
      ),
    );
  }

  @override
  AutoDisposeAsyncNotifierProviderElement<AdminReports, List<Report>>
      createElement() {
    return _AdminReportsProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is AdminReportsProvider && other.status == status;
  }

  @override
  int get hashCode {
    var hash = _SystemHash.combine(0, runtimeType.hashCode);
    hash = _SystemHash.combine(hash, status.hashCode);

    return _SystemHash.finish(hash);
  }
}

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
mixin AdminReportsRef on AutoDisposeAsyncNotifierProviderRef<List<Report>> {
  /// The parameter `status` of this provider.
  String get status;
}

class _AdminReportsProviderElement
    extends AutoDisposeAsyncNotifierProviderElement<AdminReports, List<Report>>
    with AdminReportsRef {
  _AdminReportsProviderElement(super.provider);

  @override
  String get status => (origin as AdminReportsProvider).status;
}
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
