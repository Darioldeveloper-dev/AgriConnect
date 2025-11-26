import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger/logger.dart';

/// Advanced network connectivity service
/// Provides real-time network status monitoring and retry mechanisms
class NetworkService {
  final Connectivity _connectivity;
  final _logger = Logger();
  
  StreamSubscription<ConnectivityResult>? _subscription;
  final _statusController = StreamController<NetworkStatus>.broadcast();
  NetworkStatus _currentStatus = NetworkStatus.unknown;

  NetworkService({Connectivity? connectivity})
      : _connectivity = connectivity ?? Connectivity();

  /// Stream of network status changes
  Stream<NetworkStatus> get statusStream => _statusController.stream;

  /// Current network status
  NetworkStatus get currentStatus => _currentStatus;

  /// Initialize network monitoring
  Future<void> initialize() async {
    _logger.i('NetworkService: Initializing...');
    
    // Check initial status
    final result = await _connectivity.checkConnectivity();
    _updateStatus(result);

    // Listen to changes
    _subscription = _connectivity.onConnectivityChanged.listen(
      _updateStatus,
      onError: (error) {
        _logger.e('NetworkService: Stream error - $error');
      },
    );
    
    _logger.i('NetworkService: Initialized with status $_currentStatus');
  }

  void _updateStatus(ConnectivityResult result) {
    final newStatus = _mapConnectivityResult(result);
    
    if (newStatus != _currentStatus) {
      _logger.i('NetworkService: Status changed from $_currentStatus to $newStatus');
      _currentStatus = newStatus;
      _statusController.add(newStatus);
    }
  }

  NetworkStatus _mapConnectivityResult(ConnectivityResult result) {
    switch (result) {
      case ConnectivityResult.wifi:
        return NetworkStatus.wifi;
      case ConnectivityResult.mobile:
        return NetworkStatus.mobile;
      case ConnectivityResult.ethernet:
        return NetworkStatus.ethernet;
      case ConnectivityResult.vpn:
        return NetworkStatus.vpn;
      case ConnectivityResult.none:
        return NetworkStatus.offline;
      default:
        return NetworkStatus.unknown;
    }
  }

  /// Check if currently online
  bool get isOnline => _currentStatus != NetworkStatus.offline;

  /// Check if currently offline
  bool get isOffline => _currentStatus == NetworkStatus.offline;

  /// Wait for connection to be restored
  Future<void> waitForConnection({
    Duration timeout = const Duration(seconds: 30),
  }) async {
    if (isOnline) return;

    _logger.d('NetworkService: Waiting for connection...');
    
    await statusStream
        .where((status) => status != NetworkStatus.offline)
        .first
        .timeout(
          timeout,
          onTimeout: () {
            _logger.w('NetworkService: Wait for connection timed out');
            throw TimeoutException('No network connection restored within timeout');
          },
        );
    
    _logger.i('NetworkService: Connection restored');
  }

  /// Execute operation with network retry
  Future<T> executeWithRetry<T>({
    required Future<T> Function() operation,
    int maxRetries = 3,
    Duration retryDelay = const Duration(seconds: 2),
    bool waitForConnection = true,
  }) async {
    int attempts = 0;

    while (attempts < maxRetries) {
      try {
        // Wait for connection if offline and waitForConnection is true
        if (isOffline && waitForConnection) {
          _logger.d('NetworkService: Offline, waiting for connection...');
          await this.waitForConnection(timeout: const Duration(seconds: 15));
        }

        attempts++;
        _logger.d('NetworkService: Executing operation (attempt $attempts/$maxRetries)');
        return await operation();
      } catch (e) {
        _logger.w('NetworkService: Operation failed (attempt $attempts): $e');
        
        if (attempts >= maxRetries) {
          _logger.e('NetworkService: All retries exhausted');
          rethrow;
        }

        // Exponential backoff
        final delay = retryDelay * attempts;
        _logger.d('NetworkService: Retrying in ${delay.inSeconds}s...');
        await Future.delayed(delay);
      }
    }

    throw Exception('Operation failed after $maxRetries attempts');
  }

  /// Dispose resources
  void dispose() {
    _subscription?.cancel();
    _statusController.close();
    _logger.i('NetworkService: Disposed');
  }
}

/// Network status enum
enum NetworkStatus {
  wifi,
  mobile,
  ethernet,
  vpn,
  offline,
  unknown,
}

/// Extension on NetworkStatus
extension NetworkStatusExtension on NetworkStatus {
  String get displayName {
    switch (this) {
      case NetworkStatus.wifi:
        return 'WiFi';
      case NetworkStatus.mobile:
        return 'Mobile Data';
      case NetworkStatus.ethernet:
        return 'Ethernet';
      case NetworkStatus.vpn:
        return 'VPN';
      case NetworkStatus.offline:
        return 'Offline';
      case NetworkStatus.unknown:
        return 'Unknown';
    }
  }

  bool get isConnected => this != NetworkStatus.offline && this != NetworkStatus.unknown;
}

/// Provider for network service
final networkServiceProvider = Provider<NetworkService>((ref) {
  final service = NetworkService();
  service.initialize();
  ref.onDispose(() => service.dispose());
  return service;
});

/// Provider for network status stream
final networkStatusStreamProvider = StreamProvider<NetworkStatus>((ref) {
  final service = ref.watch(networkServiceProvider);
  return service.statusStream;
});

/// Provider for current network status
final currentNetworkStatusProvider = Provider<NetworkStatus>((ref) {
  final statusAsync = ref.watch(networkStatusStreamProvider);
  return statusAsync.when(
    data: (status) => status,
    loading: () => NetworkStatus.unknown,
    error: (_, __) => NetworkStatus.unknown,
  );
});

/// Provider to check if online
final isConnectedProvider = Provider<bool>((ref) {
  final status = ref.watch(currentNetworkStatusProvider);
  return status.isConnected;
});
