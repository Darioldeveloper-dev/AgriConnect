import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

/// Keyboard shortcuts for web platform
/// Provides common shortcuts for power users
class KeyboardShortcuts extends StatelessWidget {
  final Widget child;

  const KeyboardShortcuts({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    // Only enable shortcuts on web platform
    if (!kIsWeb) return child;

    return Shortcuts(
      shortcuts: {
        // Search shortcut: Ctrl+K or Cmd+K
        LogicalKeySet(
          kIsWeb ? LogicalKeyboardKey.control : LogicalKeyboardKey.meta,
          LogicalKeyboardKey.keyK,
        ): const SearchIntent(),
        
        // Home shortcut: Ctrl+H or Cmd+H
        LogicalKeySet(
          kIsWeb ? LogicalKeyboardKey.control : LogicalKeyboardKey.meta,
          LogicalKeyboardKey.keyH,
        ): const HomeIntent(),
        
        // Messages shortcut: Ctrl+M or Cmd+M
        LogicalKeySet(
          kIsWeb ? LogicalKeyboardKey.control : LogicalKeyboardKey.meta,
          LogicalKeyboardKey.keyM,
        ): const MessagesIntent(),
        
        // Profile shortcut: Ctrl+P or Cmd+P
        LogicalKeySet(
          kIsWeb ? LogicalKeyboardKey.control : LogicalKeyboardKey.meta,
          LogicalKeyboardKey.keyP,
        ): const ProfileIntent(),
        
        // Refresh shortcut: F5 or Ctrl+R or Cmd+R
        LogicalKeySet(LogicalKeyboardKey.f5): const RefreshIntent(),
      },
      child: Actions(
        actions: {
          SearchIntent: SearchAction(),
          HomeIntent: HomeAction(),
          MessagesIntent: MessagesAction(),
          ProfileIntent: ProfileAction(),
          RefreshIntent: RefreshAction(),
        },
        child: child,
      ),
    );
  }
}

// Intent classes
class SearchIntent extends Intent {
  const SearchIntent();
}

class HomeIntent extends Intent {
  const HomeIntent();
}

class MessagesIntent extends Intent {
  const MessagesIntent();
}

class ProfileIntent extends Intent {
  const ProfileIntent();
}

class RefreshIntent extends Intent {
  const RefreshIntent();
}

// Action classes
class SearchAction extends Action<SearchIntent> {
  @override
  Object? invoke(SearchIntent intent) {
    final context = primaryFocus?.context;
    if (context != null && context.mounted) {
      // Navigate to home and focus search
      context.go('/');
      // Note: Actual search focus would need to be triggered via a provider
      // or global key. For now, just navigate to home.
    }
    return null;
  }
}

class HomeAction extends Action<HomeIntent> {
  @override
  Object? invoke(HomeIntent intent) {
    final context = primaryFocus?.context;
    if (context != null && context.mounted) {
      context.go('/');
    }
    return null;
  }
}

class MessagesAction extends Action<MessagesIntent> {
  @override
  Object? invoke(MessagesIntent intent) {
    final context = primaryFocus?.context;
    if (context != null && context.mounted) {
      context.go('/messages');
    }
    return null;
  }
}

class ProfileAction extends Action<ProfileIntent> {
  @override
  Object? invoke(ProfileIntent intent) {
    final context = primaryFocus?.context;
    if (context != null && context.mounted) {
      context.go('/profile');
    }
    return null;
  }
}

class RefreshAction extends Action<RefreshIntent> {
  @override
  Object? invoke(RefreshIntent intent) {
    // Trigger a refresh - this could be enhanced to use providers
    // For now, it's a no-op placeholder
    if (kDebugMode) {
      print('🔄 Refresh triggered via keyboard shortcut');
    }
    return null;
  }
}

/// Helper widget to show available shortcuts
class KeyboardShortcutsHelp extends StatelessWidget {
  const KeyboardShortcutsHelp({super.key});

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) {
      return const SizedBox.shrink();
    }

    return Dialog(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.keyboard, size: 28),
                const SizedBox(width: 12),
                Text(
                  'Keyboard Shortcuts',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ],
            ),
            const SizedBox(height: 24),
            _ShortcutRow(
              keys: 'Ctrl + K',
              description: 'Focus search',
            ),
            _ShortcutRow(
              keys: 'Ctrl + H',
              description: 'Go to home',
            ),
            _ShortcutRow(
              keys: 'Ctrl + M',
              description: 'Go to messages',
            ),
            _ShortcutRow(
              keys: 'Ctrl + P',
              description: 'Go to profile',
            ),
            _ShortcutRow(
              keys: 'F5',
              description: 'Refresh page',
            ),
            const SizedBox(height: 24),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Got it'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShortcutRow extends StatelessWidget {
  final String keys;
  final String description;

  const _ShortcutRow({
    required this.keys,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.grey[300]!),
            ),
            child: Text(
              keys,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              description,
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
