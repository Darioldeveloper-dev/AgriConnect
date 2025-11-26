// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_user_actions_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$userActionsRepositoryHash() =>
    r'6bc43717ca9d35e95b6753e3f9d9050e19c8b895';

/// Provider for the user actions repository
///
/// Copied from [userActionsRepository].
@ProviderFor(userActionsRepository)
final userActionsRepositoryProvider =
    AutoDisposeProvider<UserActionsRepository>.internal(
  userActionsRepository,
  name: r'userActionsRepositoryProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$userActionsRepositoryHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef UserActionsRepositoryRef
    = AutoDisposeProviderRef<UserActionsRepository>;
String _$isUserSuspendedHash() => r'a6f15850d40d6fef507bc025cc2c9c543c75bc67';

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

/// Provider for checking if a user is suspended
///
/// Copied from [isUserSuspended].
@ProviderFor(isUserSuspended)
const isUserSuspendedProvider = IsUserSuspendedFamily();

/// Provider for checking if a user is suspended
///
/// Copied from [isUserSuspended].
class IsUserSuspendedFamily extends Family<AsyncValue<bool>> {
  /// Provider for checking if a user is suspended
  ///
  /// Copied from [isUserSuspended].
  const IsUserSuspendedFamily();

  /// Provider for checking if a user is suspended
  ///
  /// Copied from [isUserSuspended].
  IsUserSuspendedProvider call(
    String userId,
  ) {
    return IsUserSuspendedProvider(
      userId,
    );
  }

  @override
  IsUserSuspendedProvider getProviderOverride(
    covariant IsUserSuspendedProvider provider,
  ) {
    return call(
      provider.userId,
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
  String? get name => r'isUserSuspendedProvider';
}

/// Provider for checking if a user is suspended
///
/// Copied from [isUserSuspended].
class IsUserSuspendedProvider extends AutoDisposeFutureProvider<bool> {
  /// Provider for checking if a user is suspended
  ///
  /// Copied from [isUserSuspended].
  IsUserSuspendedProvider(
    String userId,
  ) : this._internal(
          (ref) => isUserSuspended(
            ref as IsUserSuspendedRef,
            userId,
          ),
          from: isUserSuspendedProvider,
          name: r'isUserSuspendedProvider',
          debugGetCreateSourceHash:
              const bool.fromEnvironment('dart.vm.product')
                  ? null
                  : _$isUserSuspendedHash,
          dependencies: IsUserSuspendedFamily._dependencies,
          allTransitiveDependencies:
              IsUserSuspendedFamily._allTransitiveDependencies,
          userId: userId,
        );

  IsUserSuspendedProvider._internal(
    super._createNotifier, {
    required super.name,
    required super.dependencies,
    required super.allTransitiveDependencies,
    required super.debugGetCreateSourceHash,
    required super.from,
    required this.userId,
  }) : super.internal();

  final String userId;

  @override
  Override overrideWith(
    FutureOr<bool> Function(IsUserSuspendedRef provider) create,
  ) {
    return ProviderOverride(
      origin: this,
      override: IsUserSuspendedProvider._internal(
        (ref) => create(ref as IsUserSuspendedRef),
        from: from,
        name: null,
        dependencies: null,
        allTransitiveDependencies: null,
        debugGetCreateSourceHash: null,
        userId: userId,
      ),
    );
  }

  @override
  AutoDisposeFutureProviderElement<bool> createElement() {
    return _IsUserSuspendedProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is IsUserSuspendedProvider && other.userId == userId;
  }

  @override
  int get hashCode {
    var hash = _SystemHash.combine(0, runtimeType.hashCode);
    hash = _SystemHash.combine(hash, userId.hashCode);

    return _SystemHash.finish(hash);
  }
}

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
mixin IsUserSuspendedRef on AutoDisposeFutureProviderRef<bool> {
  /// The parameter `userId` of this provider.
  String get userId;
}

class _IsUserSuspendedProviderElement
    extends AutoDisposeFutureProviderElement<bool> with IsUserSuspendedRef {
  _IsUserSuspendedProviderElement(super.provider);

  @override
  String get userId => (origin as IsUserSuspendedProvider).userId;
}

String _$userActionHistoryHash() => r'22f85e173eba24e15e33ef9381a23285c9546f25';

/// Provider for getting user's action history
///
/// Copied from [userActionHistory].
@ProviderFor(userActionHistory)
const userActionHistoryProvider = UserActionHistoryFamily();

/// Provider for getting user's action history
///
/// Copied from [userActionHistory].
class UserActionHistoryFamily extends Family<AsyncValue<List<UserAction>>> {
  /// Provider for getting user's action history
  ///
  /// Copied from [userActionHistory].
  const UserActionHistoryFamily();

  /// Provider for getting user's action history
  ///
  /// Copied from [userActionHistory].
  UserActionHistoryProvider call(
    String userId,
  ) {
    return UserActionHistoryProvider(
      userId,
    );
  }

  @override
  UserActionHistoryProvider getProviderOverride(
    covariant UserActionHistoryProvider provider,
  ) {
    return call(
      provider.userId,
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
  String? get name => r'userActionHistoryProvider';
}

/// Provider for getting user's action history
///
/// Copied from [userActionHistory].
class UserActionHistoryProvider
    extends AutoDisposeFutureProvider<List<UserAction>> {
  /// Provider for getting user's action history
  ///
  /// Copied from [userActionHistory].
  UserActionHistoryProvider(
    String userId,
  ) : this._internal(
          (ref) => userActionHistory(
            ref as UserActionHistoryRef,
            userId,
          ),
          from: userActionHistoryProvider,
          name: r'userActionHistoryProvider',
          debugGetCreateSourceHash:
              const bool.fromEnvironment('dart.vm.product')
                  ? null
                  : _$userActionHistoryHash,
          dependencies: UserActionHistoryFamily._dependencies,
          allTransitiveDependencies:
              UserActionHistoryFamily._allTransitiveDependencies,
          userId: userId,
        );

  UserActionHistoryProvider._internal(
    super._createNotifier, {
    required super.name,
    required super.dependencies,
    required super.allTransitiveDependencies,
    required super.debugGetCreateSourceHash,
    required super.from,
    required this.userId,
  }) : super.internal();

  final String userId;

  @override
  Override overrideWith(
    FutureOr<List<UserAction>> Function(UserActionHistoryRef provider) create,
  ) {
    return ProviderOverride(
      origin: this,
      override: UserActionHistoryProvider._internal(
        (ref) => create(ref as UserActionHistoryRef),
        from: from,
        name: null,
        dependencies: null,
        allTransitiveDependencies: null,
        debugGetCreateSourceHash: null,
        userId: userId,
      ),
    );
  }

  @override
  AutoDisposeFutureProviderElement<List<UserAction>> createElement() {
    return _UserActionHistoryProviderElement(this);
  }

  @override
  bool operator ==(Object other) {
    return other is UserActionHistoryProvider && other.userId == userId;
  }

  @override
  int get hashCode {
    var hash = _SystemHash.combine(0, runtimeType.hashCode);
    hash = _SystemHash.combine(hash, userId.hashCode);

    return _SystemHash.finish(hash);
  }
}

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
mixin UserActionHistoryRef on AutoDisposeFutureProviderRef<List<UserAction>> {
  /// The parameter `userId` of this provider.
  String get userId;
}

class _UserActionHistoryProviderElement
    extends AutoDisposeFutureProviderElement<List<UserAction>>
    with UserActionHistoryRef {
  _UserActionHistoryProviderElement(super.provider);

  @override
  String get userId => (origin as UserActionHistoryProvider).userId;
}

String _$adminUserActionsHash() => r'd84d77f2f21b62dfc1c272141fc51ffbe156bc9e';

/// Provider for user actions management
///
/// Copied from [AdminUserActions].
@ProviderFor(AdminUserActions)
final adminUserActionsProvider = AutoDisposeAsyncNotifierProvider<
    AdminUserActions, List<UserAction>>.internal(
  AdminUserActions.new,
  name: r'adminUserActionsProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$adminUserActionsHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

typedef _$AdminUserActions = AutoDisposeAsyncNotifier<List<UserAction>>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
