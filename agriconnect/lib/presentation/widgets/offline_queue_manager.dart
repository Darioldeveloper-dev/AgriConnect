import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/network_service.dart';
import '../../core/utils/offline_error_queue.dart';
import '../../application/providers/app_providers.dart';

/// Widget to display offline queue status and process it when online
class OfflineQueueManager extends ConsumerStatefulWidget {
  const OfflineQueueManager({super.key});

  @override
  ConsumerState<OfflineQueueManager> createState() => _OfflineQueueManagerState();
}

class _OfflineQueueManagerState extends ConsumerState<OfflineQueueManager> {
  int _queueSize = 0;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _loadQueueSize();
  }

  Future<void> _loadQueueSize() async {
    final size = await OfflineErrorQueue.getQueueSize();
    if (mounted) {
      setState(() => _queueSize = size);
    }
  }

  Future<void> _processQueue() async {
    if (_isProcessing) return;

    setState(() => _isProcessing = true);

    try {
      final processedCount = await OfflineErrorQueue.processQueue(
        processor: (operation, data) async {
          // TODO: Implement actual operation retry logic
          // This would dispatch to the appropriate service based on operation type
          print('Processing offline operation: $operation');
          await Future.delayed(const Duration(milliseconds: 500));
        },
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Processed $processedCount pending operations'),
            backgroundColor: Colors.green,
          ),
        );
        await _loadQueueSize();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to process offline queue: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isOnline = ref.watch(isOnlineProvider);

    if (_queueSize == 0) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isOnline ? Colors.blue.shade50 : Colors.orange.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isOnline ? Colors.blue : Colors.orange,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isOnline ? Icons.cloud_queue : Icons.cloud_off,
            color: isOnline ? Colors.blue : Colors.orange,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$_queueSize pending operations',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (isOnline)
                  const Text(
                    'Tap to retry failed operations',
                    style: TextStyle(fontSize: 12),
                  )
                else
                  const Text(
                    'Will retry when connection is restored',
                    style: TextStyle(fontSize: 12),
                  ),
              ],
            ),
          ),
          if (isOnline)
            _isProcessing
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : IconButton(
                    icon: const Icon(Icons.refresh),
                    onPressed: _processQueue,
                    tooltip: 'Retry now',
                  ),
        ],
      ),
    );
  }
}
