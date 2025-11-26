import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:logger/logger.dart';

/// Offline error queue for retry when connection is restored
/// Stores failed operations and retries them when back online
class OfflineErrorQueue {
  static final _logger = Logger();
  static const String _queueKey = 'offline_error_queue';
  static const int _maxQueueSize = 50; // Prevent unlimited growth

  /// Queue item structure
  static Future<void> addToQueue({
    required String operation,
    required Map<String, dynamic> data,
    required String errorMessage,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final queueJson = prefs.getString(_queueKey) ?? '[]';
      final queue = List<Map<String, dynamic>>.from(jsonDecode(queueJson));

      // Add new item
      queue.add({
        'operation': operation,
        'data': data,
        'errorMessage': errorMessage,
        'timestamp': DateTime.now().toIso8601String(),
        'retryCount': 0,
      });

      // Limit queue size
      if (queue.length > _maxQueueSize) {
        queue.removeAt(0); // Remove oldest
        _logger.w('Offline queue size limit reached. Removing oldest item.');
      }

      await prefs.setString(_queueKey, jsonEncode(queue));
      _logger.d('Added operation to offline queue: $operation');
    } catch (e) {
      _logger.e('Failed to add to offline queue: $e');
    }
  }

  /// Get all queued operations
  static Future<List<Map<String, dynamic>>> getQueue() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final queueJson = prefs.getString(_queueKey) ?? '[]';
      return List<Map<String, dynamic>>.from(jsonDecode(queueJson));
    } catch (e) {
      _logger.e('Failed to get offline queue: $e');
      return [];
    }
  }

  /// Clear entire queue
  static Future<void> clearQueue() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_queueKey);
      _logger.d('Offline queue cleared');
    } catch (e) {
      _logger.e('Failed to clear offline queue: $e');
    }
  }

  /// Remove specific item from queue
  static Future<void> removeFromQueue(int index) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final queueJson = prefs.getString(_queueKey) ?? '[]';
      final queue = List<Map<String, dynamic>>.from(jsonDecode(queueJson));

      if (index >= 0 && index < queue.length) {
        queue.removeAt(index);
        await prefs.setString(_queueKey, jsonEncode(queue));
        _logger.d('Removed item $index from offline queue');
      }
    } catch (e) {
      _logger.e('Failed to remove from offline queue: $e');
    }
  }

  /// Increment retry count for an item
  static Future<void> incrementRetryCount(int index) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final queueJson = prefs.getString(_queueKey) ?? '[]';
      final queue = List<Map<String, dynamic>>.from(jsonDecode(queueJson));

      if (index >= 0 && index < queue.length) {
        queue[index]['retryCount'] = (queue[index]['retryCount'] ?? 0) + 1;
        queue[index]['lastRetryAt'] = DateTime.now().toIso8601String();
        await prefs.setString(_queueKey, jsonEncode(queue));
      }
    } catch (e) {
      _logger.e('Failed to increment retry count: $e');
    }
  }

  /// Get queue size
  static Future<int> getQueueSize() async {
    final queue = await getQueue();
    return queue.length;
  }

  /// Process queue (call when connection is restored)
  /// Returns number of successfully processed items
  static Future<int> processQueue({
    required Future<void> Function(String operation, Map<String, dynamic> data) processor,
    int maxRetries = 3,
  }) async {
    int successCount = 0;
    final queue = await getQueue();

    if (queue.isEmpty) {
      _logger.d('Offline queue is empty');
      return 0;
    }

    _logger.i('Processing offline queue (${queue.length} items)...');

    for (int i = queue.length - 1; i >= 0; i--) {
      final item = queue[i];
      final retryCount = item['retryCount'] ?? 0;

      if (retryCount >= maxRetries) {
        _logger.w('Max retries reached for item $i. Removing from queue.');
        await removeFromQueue(i);
        continue;
      }

      try {
        await processor(item['operation'], item['data']);
        await removeFromQueue(i);
        successCount++;
        _logger.d('Successfully processed queued operation: ${item['operation']}');
      } catch (e) {
        _logger.w('Failed to process queued operation: $e');
        await incrementRetryCount(i);
      }
    }

    _logger.i('Processed offline queue: $successCount/${ queue.length} successful');
    return successCount;
  }
}
