import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service to handle notification permission requests for Android 13+
/// NOTE: Actual permissions require permission_handler package in production
class NotificationPermissionService {
  static const String _permissionAskedKey = 'notification_permission_asked';
  static const String _permissionGrantedKey = 'notification_permission_granted';

  /// Check if permission dialog has been shown before
  static Future<bool> hasAskedForPermission() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_permissionAskedKey) ?? false;
  }

  /// Request notification permissions (Android 13+)
  static Future<bool> requestPermission(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    
    // Mark as asked
    await prefs.setBool(_permissionAskedKey, true);

    // Show educational dialog first
    final shouldAsk = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const _NotificationPermissionDialog(),
    );

    if (shouldAsk == true) {
      // TODO: Add permission_handler package for production
      // For now, simulate permission grant
      // In production:
      // final status = await Permission.notification.request();
      // final granted = status.isGranted;
      
      await prefs.setBool(_permissionGrantedKey, true);
      return true;
    }

    await prefs.setBool(_permissionGrantedKey, false);
    return false;
  }

  /// Check if permissions are granted
  static Future<bool> isPermissionGranted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_permissionGrantedKey) ?? false;
  }

  /// Show permission rationale on first launch
  static Future<void> showFirstLaunchPermissionDialog(BuildContext context) async {
    final hasAsked = await hasAskedForPermission();
    
    if (!hasAsked && context.mounted) {
      await requestPermission(context);
    }
  }
}

class _NotificationPermissionDialog extends StatelessWidget {
  const _NotificationPermissionDialog();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(Icons.notifications_active, size: 56, color: Color(0xFF10B981)),
      title: const Text('Stay Updated'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Enable notifications to receive:',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          _PermissionBenefit(
            icon: Icons.message,
            text: 'New messages from buyers',
          ),
          const SizedBox(height: 8),
          _PermissionBenefit(
            icon: Icons.bookmark,
            text: 'Updates on saved listings',
          ),
          const SizedBox(height: 8),
          _PermissionBenefit(
            icon: Icons.trending_down,
            text: 'Price drop alerts',
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 20, color: Colors.blue.shade700),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'You can change this anytime in Settings',
                    style: TextStyle(fontSize: 12, color: Colors.blue.shade900),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Not Now'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Enable Notifications'),
        ),
      ],
    );
  }
}

class _PermissionBenefit extends StatelessWidget {
  final IconData icon;
  final String text;

  const _PermissionBenefit({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: const Color(0xFF10B981)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 14),
          ),
        ),
      ],
    );
  }
}
