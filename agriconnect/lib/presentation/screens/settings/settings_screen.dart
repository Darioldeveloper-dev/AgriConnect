import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../application/providers/app_providers.dart';
import '../../../application/notifiers/auth_notifier.dart';
import '../../../core/utils/performance_monitor.dart';
import '../../../core/utils/keyboard_shortcuts.dart';
import '../../../domain/entities/crop.dart';
import '../../../domain/entities/user.dart';

// Notification settings model
class NotificationSettings {
  final bool newMessages;
  final bool savedCropUpdates;
  final bool priceDrops;

  const NotificationSettings({
    this.newMessages = true,
    this.savedCropUpdates = true,
    this.priceDrops = false,
  });

  NotificationSettings copyWith({
    bool? newMessages,
    bool? savedCropUpdates,
    bool? priceDrops,
  }) {
    return NotificationSettings(
      newMessages: newMessages ?? this.newMessages,
      savedCropUpdates: savedCropUpdates ?? this.savedCropUpdates,
      priceDrops: priceDrops ?? this.priceDrops,
    );
  }
}

// Notification settings provider
final notificationSettingsProvider = StateNotifierProvider<NotificationSettingsNotifier, NotificationSettings>((ref) {
  return NotificationSettingsNotifier();
});

class NotificationSettingsNotifier extends StateNotifier<NotificationSettings> {
  NotificationSettingsNotifier() : super(const NotificationSettings()) {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    state = NotificationSettings(
      newMessages: prefs.getBool('notif_new_messages') ?? true,
      savedCropUpdates: prefs.getBool('notif_saved_crop_updates') ?? true,
      priceDrops: prefs.getBool('notif_price_drops') ?? false,
    );
  }

  Future<void> toggleNewMessages(bool value) async {
    state = state.copyWith(newMessages: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notif_new_messages', value);
  }

  Future<void> toggleSavedCropUpdates(bool value) async {
    state = state.copyWith(savedCropUpdates: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notif_saved_crop_updates', value);
  }

  Future<void> togglePriceDrops(bool value) async {
    state = state.copyWith(priceDrops: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notif_price_drops', value);
  }
}

// Theme mode provider
final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier();
});

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier() : super(ThemeMode.system) {
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final themeString = prefs.getString('theme') ?? 'system';
    state = _themeModeFromString(themeString);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme', _stringFromThemeMode(mode));
  }

  ThemeMode _themeModeFromString(String value) {
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  String _stringFromThemeMode(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      default:
        return 'system';
    }
  }
}

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final userAsync = ref.watch(currentUserProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        children: [
          // Appearance Section
          _SectionHeader(title: 'Appearance'),
          _SettingsTile(
            icon: Icons.palette,
            title: 'Theme',
            subtitle: _getThemeLabel(themeMode),
            onTap: () => _showThemeDialog(context, ref),
          ),
          const Divider(),

          // Notifications Section
          _SectionHeader(title: 'Notifications'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber[200]!),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 20, color: Colors.amber[900]),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '🚧 Push notifications are coming soon! Settings will be saved for when the feature launches.',
                      style: TextStyle(fontSize: 13, color: Colors.amber[900]),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Consumer(
            builder: (context, ref, child) {
              final settings = ref.watch(notificationSettingsProvider);
              return Column(
                children: [
                  SwitchListTile(
                    secondary: const Icon(Icons.message),
                    title: const Text('New Messages'),
                    subtitle: const Text('Get notified when you receive a message (Coming Soon)'),
                    value: settings.newMessages,
                    onChanged: (value) {
                      ref.read(notificationSettingsProvider.notifier).toggleNewMessages(value);
                    },
                  ),
                  SwitchListTile(
                    secondary: const Icon(Icons.bookmark),
                    title: const Text('Saved Crop Updates'),
                    subtitle: const Text('Alerts when saved crops are updated (Coming Soon)'),
                    value: settings.savedCropUpdates,
                    onChanged: (value) {
                      ref.read(notificationSettingsProvider.notifier).toggleSavedCropUpdates(value);
                    },
                  ),
                  SwitchListTile(
                    secondary: const Icon(Icons.trending_down),
                    title: const Text('Price Drops'),
                    subtitle: const Text('Notify when saved crops drop in price (Coming Soon)'),
                    value: settings.priceDrops,
                    onChanged: (value) {
                      ref.read(notificationSettingsProvider.notifier).togglePriceDrops(value);
                    },
                  ),
                ],
              );
            },
          ),
          const Divider(),

          // Privacy Section
          _SectionHeader(title: 'Privacy'),
          _SettingsTile(
            icon: Icons.privacy_tip,
            title: 'Profile Visibility',
            subtitle: 'Public',
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Coming soon!')),
              );
            },
          ),
          const Divider(),

          // About Section
          _SectionHeader(title: 'About'),
          _SettingsTile(
            icon: Icons.info,
            title: 'App Version',
            subtitle: '1.0.0',
            onTap: null,
          ),
          _SettingsTile(
            icon: Icons.speed,
            title: 'Performance Stats',
            subtitle: 'View app performance metrics (Coming Soon)',
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('🚧 Performance tracking is coming soon!'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
          ),
          if (kIsWeb)
            _SettingsTile(
              icon: Icons.keyboard,
              title: 'Keyboard Shortcuts',
              subtitle: 'View available shortcuts (Web)',
              onTap: () => _showKeyboardShortcuts(context),
            ),
          _SettingsTile(
            icon: Icons.help,
            title: 'Help & FAQ',
            subtitle: 'Get answers to common questions',
            onTap: () => context.push('/help'),
          ),
          _SettingsTile(
            icon: Icons.description,
            title: 'Terms of Service',
            subtitle: 'Read our terms (Draft - requires legal review)',
            onTap: () => _showLegalDocument(context, 'Terms of Service', 'assets/legal/terms_of_service.md'),
          ),
          _SettingsTile(
            icon: Icons.security,
            title: 'Privacy Policy',
            subtitle: 'Read our privacy policy (Draft - requires legal review)',
            onTap: () => _showLegalDocument(context, 'Privacy Policy', 'assets/legal/privacy_policy.md'),
          ),
          const Divider(),

          // Data Management Section
          _SectionHeader(title: 'Data Management'),
          _SettingsTile(
            icon: Icons.download,
            title: 'Export My Data',
            subtitle: 'Download your profile and listings',
            onTap: () => _exportUserData(context, ref),
          ),
          _SettingsTile(
            icon: Icons.backup,
            title: 'Backup Settings',
            subtitle: 'Export app settings and drafts',
            onTap: () => _backupSettings(context),
          ),
          _SettingsTile(
            icon: Icons.restore,
            title: 'Restore Settings',
            subtitle: 'Import settings from backup',
            onTap: () => _restoreSettings(context),
          ),
          const Divider(),

          // Account Section
          _SectionHeader(title: 'Account'),
          _SettingsTile(
            icon: Icons.security,
            title: 'Account Security',
            subtitle: 'Password, email, and account deletion',
            onTap: () => context.push('/account-security'),
          ),
          // Show restore admin option for non-admin, non-super-admin users
          if (userAsync.value != null && 
              !userAsync.value!.isAdmin && 
              !userAsync.value!.isSuperAdmin)
            _SettingsTile(
              icon: Icons.admin_panel_settings,
              title: 'Restore Admin Access',
              subtitle: 'Were you an admin? Restore your access here',
              onTap: () => _showRestoreAdminDialog(context, ref, userAsync.value!),
            ),
          _SettingsTile(
            icon: Icons.logout,
            title: 'Logout',
            subtitle: 'Sign out of your account',
            onTap: () => _showLogoutDialog(context, ref),
            textColor: Colors.orange,
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  String _getThemeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.dark:
        return 'Dark';
      default:
        return 'System';
    }
  }

  void _showPerformanceStats(BuildContext context) {
    final monitor = PerformanceMonitor();
    final stats = monitor.getSummary();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.speed, color: Colors.blue),
            SizedBox(width: 12),
            Text('Performance Stats'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _StatRow(
                icon: Icons.timer,
                label: 'Time to First Frame',
                value: stats['timeToFirstFrame'] != null 
                    ? '${stats['timeToFirstFrame']}ms' 
                    : 'N/A',
              ),
              const SizedBox(height: 12),
              _StatRow(
                icon: Icons.av_timer,
                label: 'Average Frame Time',
                value: stats['averageFrameTime'] != null 
                    ? '${stats['averageFrameTime']}ms' 
                    : 'N/A',
              ),
              const SizedBox(height: 12),
              _StatRow(
                icon: Icons.trending_up,
                label: 'Current FPS',
                value: stats['currentFPS'] ?? 'N/A',
                valueColor: _getFPSColor(stats['currentFPS']),
              ),
              const SizedBox(height: 12),
              _StatRow(
                icon: Icons.warning_amber,
                label: 'Dropped Frames',
                value: '${stats['droppedFrames']} (${stats['droppedFramesPercentage'] ?? '0'}%)',
                valueColor: (stats['droppedFrames'] as int? ?? 0) > 10 
                    ? Colors.orange 
                    : Colors.green,
              ),
              const SizedBox(height: 12),
              _StatRow(
                icon: Icons.data_usage,
                label: 'Samples Collected',
                value: '${stats['totalFramesSampled']}',
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'These metrics help identify performance issues',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              monitor.logMetrics();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Metrics logged to console')),
              );
            },
            child: const Text('Log to Console'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Color _getFPSColor(String? fps) {
    if (fps == null || fps == 'N/A') return Colors.grey;
    final fpsValue = double.tryParse(fps) ?? 0;
    if (fpsValue >= 55) return Colors.green;
    if (fpsValue >= 45) return Colors.orange;
    return Colors.red;
  }

  void _showKeyboardShortcuts(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => const KeyboardShortcutsHelp(),
    );
  }

  Future<void> _showLegalDocument(BuildContext context, String title, String assetPath) async {
    try {
      final content = await rootBundle.loadString(assetPath);
      if (!context.mounted) return;
      
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.warning, color: Colors.orange, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text(title)),
            ],
          ),
          content: Container(
            width: double.maxFinite,
            constraints: const BoxConstraints(maxHeight: 500),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      border: Border.all(color: Colors.orange),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '⚠️ DRAFT DOCUMENT',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.orange,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'This document requires review by a qualified attorney before production use.',
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    content,
                    style: const TextStyle(fontSize: 12, height: 1.5),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading document: $e')),
      );
    }
  }

  void _showThemeDialog(BuildContext context, WidgetRef ref) {
    final currentTheme = ref.read(themeModeProvider);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Choose Theme'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<ThemeMode>(
              title: const Text('Light'),
              value: ThemeMode.light,
              groupValue: currentTheme,
              onChanged: (value) {
                if (value != null) {
                  ref.read(themeModeProvider.notifier).setThemeMode(value);
                  Navigator.pop(context);
                }
              },
            ),
            RadioListTile<ThemeMode>(
              title: const Text('Dark'),
              value: ThemeMode.dark,
              groupValue: currentTheme,
              onChanged: (value) {
                if (value != null) {
                  ref.read(themeModeProvider.notifier).setThemeMode(value);
                  Navigator.pop(context);
                }
              },
            ),
            RadioListTile<ThemeMode>(
              title: const Text('System'),
              value: ThemeMode.system,
              groupValue: currentTheme,
              onChanged: (value) {
                if (value != null) {
                  ref.read(themeModeProvider.notifier).setThemeMode(value);
                  Navigator.pop(context);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportUserData(BuildContext context, WidgetRef ref) async {
    try {
      final user = ref.read(currentUserProvider).value;
      if (user == null) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please login first')),
          );
        }
        return;
      }

      // Show loading dialog
      if (context.mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const Center(
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Preparing your data...'),
                  ],
                ),
              ),
            ),
          ),
        );
      }

      // Fetch user's crops
      final crops = await ref.read(mycropsProvider.future);
      
      // Prepare export data
      final exportData = {
        'exported_at': DateTime.now().toIso8601String(),
        'user': {
          'id': user.id,
          'name': user.name,
          'email': user.email,
          'phone': user.phone,
          'role': user.role,
          'bio': user.bio,
          'location_county': user.locationCounty,
          'location_subcounty': user.locationSubcounty,
          'avatar_url': user.avatarUrl,
          'created_at': user.createdAt.toIso8601String(),
        },
        'listings': crops.map((crop) => {
          'id': crop.id,
          'crop_name': crop.cropName,
          'category': crop.category.displayName,
          'price': crop.price,
          'unit': crop.unit.displayName,
          'quantity_available': crop.quantityAvailable,
          'description': crop.description,
          'location_county': crop.locationCounty,
          'location_subcounty': crop.locationSubcounty,
          'status': crop.status.toString(),
          'image_urls': crop.imageUrls,
          'created_at': crop.createdAt.toIso8601String(),
          'expires_at': crop.expiresAt.toIso8601String(),
        }).toList(),
        'statistics': {
          'total_listings': crops.length,
          'active_listings': crops.where((c) => c.status == ListingStatus.available).length,
          'sold_listings': crops.where((c) => c.status == ListingStatus.sold).length,
          'expired_listings': crops.where((c) => c.status == ListingStatus.expired).length,
        },
      };

      final jsonString = const JsonEncoder.withIndent('  ').convert(exportData);

      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog

        // Show export dialog with copy option
        showDialog(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.download, color: Colors.green),
                SizedBox(width: 12),
                Text('Data Export Ready'),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Your data has been prepared in JSON format.',
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: SelectableText(
                      jsonString.length > 500 
                          ? '${jsonString.substring(0, 500)}...\n\n[${jsonString.length} total characters]'
                          : jsonString,
                      style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Total size: ${(jsonString.length / 1024).toStringAsFixed(1)} KB',
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
            actions: [
              OutlinedButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Close'),
              ),
              FilledButton.icon(
                icon: const Icon(Icons.copy),
                label: const Text('Copy to Clipboard'),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: jsonString));
                  Navigator.pop(dialogContext);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.white),
                          SizedBox(width: 12),
                          Text('Data copied! Paste into a text file to save.'),
                        ],
                      ),
                      duration: Duration(seconds: 4),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog if open
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Export failed: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _backupSettings(BuildContext context) async {
    try {
      // Show loading dialog
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 20),
              Text('Creating backup...'),
            ],
          ),
        ),
      );

      final prefs = await SharedPreferences.getInstance();
      
      // Gather all settings
      final backup = {
        'version': '1.0.0',
        'timestamp': DateTime.now().toIso8601String(),
        'settings': {
          'newMessageNotifications': prefs.getBool('newMessageNotifications') ?? true,
          'savedCropUpdates': prefs.getBool('savedCropUpdates') ?? true,
        },
        'drafts': {
          'cropTitle': prefs.getString('draft_crop_title'),
          'cropDescription': prefs.getString('draft_crop_description'),
          'cropCategory': prefs.getString('draft_crop_category'),
          'cropPrice': prefs.getString('draft_crop_price'),
          'cropQuantity': prefs.getString('draft_crop_quantity'),
          'cropUnit': prefs.getString('draft_crop_unit'),
          'cropLocation': prefs.getString('draft_crop_location'),
        },
      };

      // Remove null values from drafts
      backup['drafts'] = Map.fromEntries(
        (backup['drafts'] as Map<String, dynamic>).entries.where((e) => e.value != null),
      );

      // Convert to formatted JSON
      const encoder = JsonEncoder.withIndent('  ');
      final jsonString = encoder.convert(backup);
      final sizeKB = (jsonString.length / 1024).toStringAsFixed(1);

      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog

        // Show backup with copy option
        final dialogContext = context;
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.backup, color: Colors.green),
                SizedBox(width: 12),
                Text('Backup Ready'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Backup size: $sizeKB KB'),
                const SizedBox(height: 12),
                const Text(
                  'Copy the backup data and save it to a secure location. You can restore it later.',
                  style: TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  constraints: const BoxConstraints(maxHeight: 200),
                  child: SingleChildScrollView(
                    child: SelectableText(
                      jsonString,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
              FilledButton.icon(
                icon: const Icon(Icons.copy),
                label: const Text('Copy to Clipboard'),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: jsonString));
                  Navigator.pop(context);
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.white),
                          SizedBox(width: 12),
                          Text('Backup copied! Save it to a secure location.'),
                        ],
                      ),
                      duration: Duration(seconds: 4),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog if open
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Backup failed: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _restoreSettings(BuildContext context) async {
    // Show input dialog for backup JSON
    final textController = TextEditingController();
    
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.restore, color: Colors.blue),
            SizedBox(width: 12),
            Text('Restore Settings'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Paste your backup data below:',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: textController,
              maxLines: 8,
              decoration: const InputDecoration(
                hintText: '{ "version": "1.0.0", ... }',
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.all(12),
              ),
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange),
              ),
              child: const Row(
                children: [
                  Icon(Icons.warning, color: Colors.orange, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'This will overwrite your current settings',
                      style: TextStyle(fontSize: 12),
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
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    try {
      // Show loading
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 20),
              Text('Restoring backup...'),
            ],
          ),
        ),
      );

      // Parse JSON
      final backupText = textController.text.trim();
      if (backupText.isEmpty) {
        throw Exception('Backup data is empty');
      }

      final backup = jsonDecode(backupText) as Map<String, dynamic>;
      
      // Validate version
      if (backup['version'] != '1.0.0') {
        throw Exception('Unsupported backup version');
      }

      final prefs = await SharedPreferences.getInstance();

      // Restore settings
      if (backup['settings'] != null) {
        final settings = backup['settings'] as Map<String, dynamic>;
        if (settings['newMessageNotifications'] != null) {
          await prefs.setBool('newMessageNotifications', settings['newMessageNotifications'] as bool);
        }
        if (settings['savedCropUpdates'] != null) {
          await prefs.setBool('savedCropUpdates', settings['savedCropUpdates'] as bool);
        }
      }

      // Restore drafts
      if (backup['drafts'] != null) {
        final drafts = backup['drafts'] as Map<String, dynamic>;
        for (final entry in drafts.entries) {
          if (entry.value != null) {
            await prefs.setString(entry.key, entry.value.toString());
          }
        }
      }

      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 12),
                Text('Settings restored from ${backup['timestamp']}'),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog if open
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Restore failed: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    }
  }

  void _showRestoreAdminDialog(BuildContext context, WidgetRef ref, user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.admin_panel_settings, color: Colors.orange),
            SizedBox(width: 12),
            Text('Restore Admin Access'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This will restore your admin privileges and give you access to the admin panel.',
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue[200]!),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.blue[700]),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'You can switch back to Farmer/Buyer anytime from your profile.',
                      style: TextStyle(fontSize: 13, color: Colors.blue[900]),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(context);
              
              try {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Row(
                      children: [
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        ),
                        SizedBox(width: 12),
                        Text('Restoring admin access...'),
                      ],
                    ),
                    duration: Duration(seconds: 2),
                  ),
                );

                final authRepo = ref.read(authRepositoryProvider);
                await authRepo.updateRole(
                  userId: user.id,
                  newRole: UserRole.admin,
                  reason: 'Restored admin access from settings',
                );
                
                ref.invalidate(currentUserProvider);
                await Future.delayed(const Duration(milliseconds: 500));
                
                if (context.mounted) {
                  ScaffoldMessenger.of(context).clearSnackBars();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.white),
                          SizedBox(width: 12),
                          Text('✓ Admin access restored! Navigating to admin panel...'),
                        ],
                      ),
                      backgroundColor: Colors.green,
                      duration: Duration(seconds: 3),
                    ),
                  );
                  
                  await Future.delayed(const Duration(seconds: 1));
                  if (context.mounted) {
                    context.go('/admin');
                  }
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).clearSnackBars();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('✗ Failed to restore admin: ${e.toString()}'),
                      backgroundColor: Colors.red,
                      duration: const Duration(seconds: 5),
                    ),
                  );
                }
              }
            },
            style: FilledButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('Restore Admin'),
          ),
        ],
      ),
    );
  }

  void _showLogoutDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(context);
              await ref.read(authNotifierProvider).signOut();
              if (context.mounted) {
                context.go('/login');
              }
            },
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }

}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Color? textColor;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: textColor),
      title: Text(
        title,
        style: TextStyle(color: textColor),
      ),
      subtitle: Text(subtitle),
      trailing: onTap != null ? const Icon(Icons.chevron_right) : null,
      onTap: onTap,
    );
  }
}

class _StatRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _StatRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.grey[600]),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[700],
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: valueColor ?? Colors.black,
          ),
        ),
      ],
    );
  }
}
