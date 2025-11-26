import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/user.dart' as domain;
import '../../application/providers/app_providers.dart';

/// Banner displayed when admin is in test mode (switched to farmer/buyer role)
/// Shows remaining time and provides quick revert option
class TestModeBanner extends ConsumerWidget {
  const TestModeBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProvider);

    return userAsync.when(
      data: (user) {
        if (user == null) return const SizedBox.shrink();
        
        // Only show for admins who have switched roles
        if (!user.isAdmin || user.role == domain.UserRole.admin) {
          return const SizedBox.shrink();
        }

        // Admin is in test mode (showing as farmer or buyer)
        return Container(
          width: double.infinity,
          color: Colors.orange[700],
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              const Icon(Icons.science, color: Colors.white, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '🧪 Test Mode: Viewing as ${user.role.name.toUpperCase()}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => _revertToAdmin(context, ref, user),
                icon: const Icon(Icons.logout, color: Colors.white, size: 16),
                label: const Text(
                  'Exit Test Mode',
                  style: TextStyle(color: Colors.white),
                ),
                style: TextButton.styleFrom(
                  backgroundColor: Colors.black26,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Future<void> _revertToAdmin(
    BuildContext context,
    WidgetRef ref,
    domain.User user,
  ) async {
    final authRepo = ref.read(authRepositoryProvider);
    
    try {
      // Show loading
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reverting to admin role...')),
      );

      // Revert to admin role
      await authRepo.updateRole(
        userId: user.id,
        newRole: domain.UserRole.admin,
        reason: 'User manually exited test mode',
      );

      // Refresh user
      ref.invalidate(currentUserProvider);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Reverted to admin role'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to revert: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
