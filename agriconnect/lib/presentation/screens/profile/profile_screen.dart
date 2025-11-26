import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../application/providers/app_providers.dart';
import '../../../application/notifiers/auth_notifier.dart';
import '../../../domain/entities/user.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/'),
          tooltip: 'Back to Home',
        ),
        title: const Text('Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => context.push('/settings'),
            tooltip: 'Settings',
          ),
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () => context.push('/edit-profile'),
            tooltip: 'Edit Profile',
          ),
        ],
      ),
      body: userAsync.when(
        data: (user) {
          if (user == null) {
            return const Center(child: Text('Not logged in'));
          }

          return SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 32),
                
                // Admin Panel Banner (only for admins)
                if (user.role == UserRole.admin)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Card(
                      color: Colors.deepPurple.shade50,
                      child: InkWell(
                        onTap: () => context.push('/admin'),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Icon(
                                Icons.admin_panel_settings,
                                color: Colors.deepPurple,
                                size: 32,
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Admin Dashboard',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.deepPurple.shade900,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Manage users, reports, and platform settings',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.deepPurple.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.arrow_forward_ios,
                                color: Colors.deepPurple,
                                size: 16,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                if (user.role == UserRole.admin) const SizedBox(height: 16),
                
                // Profile Avatar
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 60,
                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      backgroundImage: user.avatarUrl != null
                          ? NetworkImage(user.avatarUrl!)
                          : null,
                      child: user.avatarUrl == null
                          ? Text(
                              user.name.substring(0, 1).toUpperCase(),
                              style: TextStyle(
                                fontSize: 48,
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.onPrimaryContainer,
                              ),
                            )
                          : null,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: CircleAvatar(
                        radius: 18,
                        backgroundColor: Theme.of(context).colorScheme.primary,
                        child: Icon(
                          user.isFarmer ? Icons.agriculture : Icons.shopping_bag,
                          size: 20,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Name
                Text(
                  user.name,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 4),
                
                // Member since
                Text(
                  'Member since ${_formatMemberSince(user.createdAt)}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.grey[600],
                      ),
                ),
                const SizedBox(height: 12),

                // Role Badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        user.isFarmer ? Icons.agriculture : Icons.shopping_bag,
                        size: 16,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        user.role.value.toUpperCase(),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // Stats Card (NEW!)
                _StatsCard(userId: user.id, isFarmer: user.isFarmer),
                const SizedBox(height: 16),

                // Profile Details Cards
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _ProfileDetailCard(
                        icon: Icons.email,
                        title: 'Email',
                        value: user.email,
                      ),
                      const SizedBox(height: 12),
                      
                      if (user.phone != null)
                        InkWell(
                          onTap: () {
                            final phone = user.phone!.replaceAll('+', '').replaceAll(' ', '');
                            final message = Uri.encodeComponent(
                              'Hi! I found you on AgriConnect. '
                            );
                            final whatsappUrl = 'https://wa.me/$phone?text=$message';
                            launchUrl(Uri.parse(whatsappUrl));
                          },
                          child: _ProfileDetailCard(
                            icon: Icons.phone,
                            title: 'Phone (Tap to WhatsApp)',
                            value: user.phone!,
                            trailing: Icon(Icons.open_in_new, size: 16, color: Colors.green),
                          ),
                        ),
                      if (user.phone != null) const SizedBox(height: 12),

                      _ProfileDetailCard(
                        icon: Icons.location_on,
                        title: 'Location',
                        value: user.locationSubcounty != null
                            ? '${user.locationSubcounty}, ${user.locationCounty}'
                            : user.locationCounty ?? 'Not set',
                      ),
                      const SizedBox(height: 12),

                      if (user.bio != null && user.bio!.isNotEmpty) ...[
                        _ProfileDetailCard(
                          icon: Icons.info,
                          title: 'Bio',
                          value: user.bio!,
                        ),
                        const SizedBox(height: 12),
                      ],

                      _ProfileDetailCard(
                        icon: Icons.calendar_today,
                        title: 'Member Since',
                        value: _formatDate(user.createdAt),
                      ),
                    ],
                  ),
                ),

                // Action Buttons
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      if (user.isFarmer)
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => context.push('/my-listings'),
                            icon: const Icon(Icons.inventory),
                            label: const Text('My Listings'),
                          ),
                        ),
                      if (user.isFarmer) const SizedBox(height: 12),

                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => context.push('/saved'),
                          icon: const Icon(Icons.bookmark),
                          label: const Text('Saved Crops'),
                        ),
                      ),
                      const SizedBox(height: 12),

                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => context.push('/messages'),
                          icon: const Icon(Icons.message),
                          label: const Text('Messages'),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Change Role Button - Smart role switching based on user type
                      if (user.isSuperAdmin)
                        // Super Admin: Test Mode only
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => _showSuperAdminTestModeDialog(context, ref, user),
                            icon: const Icon(Icons.visibility),
                            label: const Text('Test Mode (Preview as User)'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.purple,
                              side: const BorderSide(color: Colors.purple),
                            ),
                          ),
                        )
                      else if (user.isAdmin)
                        // Regular Admin: Can switch roles with restore option
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => _showAdminRoleDialog(context, ref, user),
                            icon: const Icon(Icons.swap_horiz),
                            label: const Text('Switch Role (Farmer/Buyer)'),
                          ),
                        )
                      else
                        // Regular Users: Farmer ⟷ Buyer switching
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => _showChangeRoleDialog(context, ref, user),
                            icon: const Icon(Icons.swap_horiz),
                            label: Text(
                              user.isFarmer 
                                ? 'Switch to Buyer' 
                                : 'Switch to Farmer',
                            ),
                          ),
                        ),
                      const SizedBox(height: 24),

                      // Logout Button
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () async {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Logout'),
                                content: const Text(
                                  'Are you sure you want to logout?',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context, false),
                                    child: const Text('Cancel'),
                                  ),
                                  FilledButton(
                                    onPressed: () => Navigator.pop(context, true),
                                    child: const Text('Logout'),
                                  ),
                                ],
                              ),
                            );

                            if (confirm == true) {
                              await ref.read(authNotifierProvider).signOut();
                            }
                          },
                          icon: const Icon(Icons.logout),
                          label: const Text('Logout'),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.red,
                          ),
                        ),
                      ),
                      const SizedBox(height: 32),

                      // App Version Info
                      FutureBuilder<PackageInfo>(
                        future: PackageInfo.fromPlatform(),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) return const SizedBox.shrink();
                          
                          final info = snapshot.data!;
                          return Column(
                            children: [
                              Divider(color: Colors.grey.shade300),
                              const SizedBox(height: 16),
                              Text(
                                'AgriConnect',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Version ${info.version} (${info.buildNumber})',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Colors.grey[600],
                                    ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '🌾 Connecting Farmers & Buyers Across Kenya',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Colors.grey[600],
                                      fontStyle: FontStyle.italic,
                                    ),
                              ),
                              const SizedBox(height: 16),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Error: $error')),
      ),
    );
  }

  String _formatMemberSince(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);
    
    if (difference.inDays < 30) {
      return 'this month';
    } else if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      return '$months ${months == 1 ? "month" : "months"} ago';
    } else {
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${months[date.month - 1]} ${date.year}';
    }
  }

  void _showSuperAdminTestModeDialog(BuildContext context, WidgetRef ref, User user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.shield, color: Colors.purple),
            SizedBox(width: 12),
            Text('Super Admin Test Mode'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.purple[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.purple[200]!),
              ),
              child: Row(
                children: [
                  Icon(Icons.verified_user, color: Colors.purple[700]),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'As super admin, you cannot lose admin access. Use this to test user experiences.',
                      style: TextStyle(color: Colors.purple[900], fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'This feature is coming soon!',
              style: TextStyle(
                color: Colors.grey[700],
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Test Mode will allow you to:\n'
              '• Preview app as Farmer or Buyer\n'
              '• Test features without losing admin access\n'
              '• Session-only (changes don\'t persist)\n'
              '• Easy "Exit Test Mode" button',
              style: TextStyle(color: Colors.grey[600], fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  void _showAdminRoleDialog(BuildContext context, WidgetRef ref, User user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.admin_panel_settings, color: Colors.orange),
            SizedBox(width: 12),
            Text('Admin: Switch Role'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red[200]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber, color: Colors.red[700]),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Warning: You will lose access to admin panel until restored!',
                        style: TextStyle(
                          color: Colors.red[900],
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Switch to test farmer or buyer features:',
                style: TextStyle(color: Colors.grey[700]),
              ),
              const SizedBox(height: 16),
            
            // Farmer option
            ListTile(
              leading: const Icon(Icons.agriculture, color: Colors.green, size: 32),
              title: const Text('🌾 Farmer', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('Create listings, manage crops, receive inquiries'),
              tileColor: Colors.green[50],
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              onTap: () {
                Navigator.pop(context);
                _performRoleSwitch(context, ref, user, UserRole.farmer, 'Farmer');
              },
            ),
            const SizedBox(height: 12),
            
            // Buyer option
            ListTile(
              leading: const Icon(Icons.shopping_bag, color: Colors.blue, size: 32),
              title: const Text('🛒 Buyer', style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('Browse crops, save favorites, contact farmers'),
              tileColor: Colors.blue[50],
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              onTap: () {
                Navigator.pop(context);
                _performRoleSwitch(context, ref, user, UserRole.buyer, 'Buyer');
              },
            ),
            const SizedBox(height: 16),
            
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue[200]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.restore, size: 18, color: Colors.blue[900]),
                      const SizedBox(width: 8),
                      Text(
                        'To Restore Admin Access:',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue[900],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '1. Go to Settings → Account\n'
                    '2. Click "Restore Admin Access"\n'
                    '3. Confirm restoration',
                    style: TextStyle(fontSize: 12, color: Colors.blue[900]),
                  ),
                ],
              ),
            ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _showChangeRoleDialog(BuildContext context, WidgetRef ref, User user) {
    final newRole = user.isFarmer ? 'Buyer' : 'Farmer';
    final newRoleEmoji = user.isFarmer ? '🛒' : '🌾';
    final currentRoleEmoji = user.isFarmer ? '🌾' : '🛒';
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.orange),
            const SizedBox(width: 12),
            const Text('Switch Role?'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Role change summary
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue[200]!),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$currentRoleEmoji ${user.role.displayName}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Icon(Icons.arrow_forward, color: Colors.blue),
                    const SizedBox(width: 12),
                    Text(
                      '$newRoleEmoji $newRole',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              
              // What changes
              Text(
                'What will change:',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              
              if (user.isFarmer) ...[
                // Switching from Farmer to Buyer
                _buildChangeItem(
                  icon: Icons.remove_circle_outline,
                  text: '"My Listings" button removed from profile',
                  isRemoved: true,
                ),
                _buildChangeItem(
                  icon: Icons.remove_circle_outline,
                  text: 'Cannot create new crop listings',
                  isRemoved: true,
                ),
                _buildChangeItem(
                  icon: Icons.remove_circle_outline,
                  text: 'No access to /add-crop screen',
                  isRemoved: true,
                ),
                _buildChangeItem(
                  icon: Icons.check_circle_outline,
                  text: 'Existing listings remain visible',
                  isRemoved: false,
                ),
                _buildChangeItem(
                  icon: Icons.check_circle_outline,
                  text: 'Can still view messages',
                  isRemoved: false,
                ),
              ] else ...[
                // Switching from Buyer to Farmer
                _buildChangeItem(
                  icon: Icons.add_circle_outline,
                  text: '"My Listings" button added to profile',
                  isRemoved: false,
                ),
                _buildChangeItem(
                  icon: Icons.add_circle_outline,
                  text: 'Can create crop listings',
                  isRemoved: false,
                ),
                _buildChangeItem(
                  icon: Icons.add_circle_outline,
                  text: 'Access to listing management features',
                  isRemoved: false,
                ),
                _buildChangeItem(
                  icon: Icons.add_circle_outline,
                  text: 'FloatingActionButton in My Listings screen',
                  isRemoved: false,
                ),
              ],
              
              const SizedBox(height: 16),
              
              // Important note
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.amber[200]!),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, size: 20, color: Colors.amber[900]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'You can switch back anytime, but your screen layout and available features will change immediately.',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.amber[900],
                        ),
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
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              final newRoleEnum = user.isFarmer ? UserRole.buyer : UserRole.farmer;
              _performRoleSwitch(context, ref, user, newRoleEnum, newRole);
            },
            child: Text('Yes, Switch to $newRole'),
          ),
        ],
      ),
    );
  }

  Future<void> _performRoleSwitch(
    BuildContext context,
    WidgetRef ref,
    User user,
    UserRole newRole,
    String newRoleName,
  ) async {
    try {
      // Show loading indicator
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
              Text('Switching role...'),
            ],
          ),
          duration: Duration(seconds: 2),
        ),
      );

      // Get auth repository and update role
      final authRepo = ref.read(authRepositoryProvider);
      
      // Determine reason for audit trail
      String reason;
      if (user.isAdmin && (newRole == UserRole.farmer || newRole == UserRole.buyer)) {
        reason = 'Admin testing $newRoleName features (test mode)';
      } else if (user.isAdmin) {
        reason = 'Admin restored to admin role';
      } else {
        reason = 'User switched from ${user.role.value} to $newRoleName';
      }
      
      await authRepo.updateRole(
        userId: user.id,
        newRole: newRole,
        reason: reason,
      );
      
      // Refresh user data to trigger UI updates
      ref.invalidate(currentUserProvider);
      
      // Wait a moment for the provider to update
      await Future.delayed(const Duration(milliseconds: 500));
      
      if (context.mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '✓ You are now a $newRoleName! Profile updated.',
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
          ),
        );
        
        // If we're currently on a farmer-only screen and switching away from farmer,
        // navigate to home to avoid confusion
        final currentRoute = GoRouter.of(context).routerDelegate.currentConfiguration.fullPath;
        if (user.isFarmer && newRole != UserRole.farmer && 
            (currentRoute.contains('/my-listings') || currentRoute.contains('/add-crop'))) {
          context.go('/');
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('✗ Failed: ${e.toString()}'),
                ),
              ],
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }
  
  Widget _buildChangeItem({
    required IconData icon,
    required String text,
    required bool isRemoved,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 18,
            color: isRemoved ? Colors.red[700] : Colors.green[700],
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                color: isRemoved ? Colors.red[900] : Colors.green[900],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[date.month - 1]} ${date.year}';
  }
}

// NEW: Stats Card Widget
class _StatsCard extends ConsumerWidget {
  final String userId;
  final bool isFarmer;

  const _StatsCard({required this.userId, required this.isFarmer});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Get user's crops to calculate stats
    final mycropsAsync = ref.watch(mycropsProvider);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: mycropsAsync.when(
          data: (crops) {
            final activeCrops = crops.where((c) => c.status.value == 'available').length;
            final totalViews = crops.fold<int>(0, (sum, c) => sum + c.viewCount);

            return Column(
              children: [
                Text(
                  '📊 Stats',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    if (isFarmer) ...[
                      _StatItem(
                        icon: Icons.inventory,
                        label: 'Crops Listed',
                        value: activeCrops.toString(),
                        color: Colors.green,
                      ),
                      _StatItem(
                        icon: Icons.visibility,
                        label: 'Total Views',
                        value: totalViews.toString(),
                        color: Colors.blue,
                      ),
                    ] else ...[
                      // Saved crops count
                      Consumer(
                        builder: (context, ref, child) {
                          final savedCropsAsync = ref.watch(savedCropsProvider);
                          final count = savedCropsAsync.maybeWhen(
                            data: (crops) => crops.length.toString(),
                            orElse: () => '0',
                          );
                          return _StatItem(
                            icon: Icons.bookmark,
                            label: 'Saved Crops',
                            value: count,
                            color: Colors.orange,
                          );
                        },
                      ),
                      // Conversations count
                      Consumer(
                        builder: (context, ref, child) {
                          final conversationsAsync = ref.watch(conversationsStreamProvider);
                          final count = conversationsAsync.maybeWhen(
                            data: (conversations) => conversations.length.toString(),
                            orElse: () => '0',
                          );
                          return _StatItem(
                            icon: Icons.message,
                            label: 'Conversations',
                            value: count,
                            color: Colors.purple,
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ],
            );
          },
          loading: () => const SizedBox(
            height: 100,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, __) => const SizedBox(
            height: 100,
            child: Center(child: Text('Stats unavailable')),
          ),
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: color, size: 32),
        const SizedBox(height: 8),
        Text(
          value,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _ProfileDetailCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Widget? trailing;

  const _ProfileDetailCard({
    required this.icon,
    required this.title,
    required this.value,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              icon,
              color: Theme.of(context).colorScheme.primary,
              size: 24,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey[600],
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}
