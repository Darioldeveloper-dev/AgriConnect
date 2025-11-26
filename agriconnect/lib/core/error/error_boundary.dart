import 'package:flutter/material.dart';
import 'package:logger/logger.dart';

/// Global error boundary widget
/// Catches unhandled errors in widget tree and displays fallback UI
class ErrorBoundary extends StatefulWidget {
  final Widget child;
  final Widget Function(FlutterErrorDetails details)? errorBuilder;

  const ErrorBoundary({
    super.key,
    required this.child,
    this.errorBuilder,
  });

  @override
  State<ErrorBoundary> createState() => _ErrorBoundaryState();
}

class _ErrorBoundaryState extends State<ErrorBoundary> {
  FlutterErrorDetails? _errorDetails;
  final _logger = Logger();

  @override
  void initState() {
    super.initState();
    // Set up error handler for this subtree
    ErrorWidget.builder = (details) {
      _logger.e('Widget error caught by ErrorBoundary', error: details.exception, stackTrace: details.stack);
      return _buildErrorWidget(details);
    };
  }

  Widget _buildErrorWidget(FlutterErrorDetails details) {
    if (widget.errorBuilder != null) {
      return widget.errorBuilder!(details);
    }

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.error_outline,
            color: Colors.red,
            size: 64,
          ),
          const SizedBox(height: 16),
          const Text(
            'Something went wrong',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'We\'re working to fix this. Please try restarting the app.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              // Clear error and rebuild
              setState(() {
                _errorDetails = null;
              });
            },
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_errorDetails != null) {
      return _buildErrorWidget(_errorDetails!);
    }
    return widget.child;
  }
}

/// Error recovery handler - provides retry mechanisms
class ErrorRecoveryHandler {
  static final _logger = Logger();

  /// Execute with retry logic
  static Future<T> withRetry<T>({
    required Future<T> Function() operation,
    int maxAttempts = 3,
    Duration delay = const Duration(seconds: 2),
    String operationName = 'Operation',
  }) async {
    int attempts = 0;
    dynamic lastError;

    while (attempts < maxAttempts) {
      try {
        attempts++;
        _logger.d('$operationName: Attempt $attempts/$maxAttempts');
        return await operation();
      } catch (e) {
        lastError = e;
        _logger.w('$operationName failed (attempt $attempts): $e');
        
        if (attempts >= maxAttempts) {
          _logger.e('$operationName: All retries exhausted');
          rethrow;
        }
        
        // Exponential backoff
        final backoffDelay = delay * attempts;
        _logger.d('Waiting ${backoffDelay.inSeconds}s before retry...');
        await Future.delayed(backoffDelay);
      }
    }

    throw lastError ?? Exception('Unknown error in $operationName');
  }

  /// Execute with timeout
  static Future<T> withTimeout<T>({
    required Future<T> Function() operation,
    Duration timeout = const Duration(seconds: 30),
    String operationName = 'Operation',
  }) async {
    try {
      return await operation().timeout(
        timeout,
        onTimeout: () {
          _logger.w('$operationName timed out after ${timeout.inSeconds}s');
          throw TimeoutException('$operationName timed out');
        },
      );
    } catch (e) {
      _logger.e('$operationName error: $e');
      rethrow;
    }
  }

  /// Execute with both retry and timeout
  static Future<T> execute<T>({
    required Future<T> Function() operation,
    int maxAttempts = 3,
    Duration timeout = const Duration(seconds: 30),
    Duration retryDelay = const Duration(seconds: 2),
    String operationName = 'Operation',
  }) async {
    return withRetry(
      operation: () => withTimeout(
        operation: operation,
        timeout: timeout,
        operationName: operationName,
      ),
      maxAttempts: maxAttempts,
      delay: retryDelay,
      operationName: operationName,
    );
  }
}

/// Timeout exception
class TimeoutException implements Exception {
  final String message;
  TimeoutException(this.message);
  
  @override
  String toString() => message;
}
