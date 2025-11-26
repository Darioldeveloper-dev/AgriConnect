import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/responsive.dart';
import '../../../application/providers/app_providers.dart';
import '../../../domain/entities/notification.dart';
import 'package:timeago/timeago.dart' as timeago;

/// Admin notifications overlay dialog
/// Follows Material Design 3 modal patterns
/// Keeps admin in context without navigation away
class AdminNotificationsDialog extends ConsumerStatefulWidget {
  const AdminNotificationsDialog({super.key});

  @override
  ConsumerState<AdminNotificationsDialog> createState() =>
      _AdminNotificationsDialogState();
}

class _AdminNotificationsDialogState
    extends ConsumerState<AdminNotificationsDialog> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final notificationsAsync = ref.watch(notificationsProvider);
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = ResponsiveHelper.isMobile(screenWidth);

    return Dialog(
      backgroundColor: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(
          ResponsiveBreakpoints.borderRadiusLarge,
        ),
      ),
      child: Container(
        width: isMobile ? double.infinity : 600,
        height: isMobile ? double.infinity : 700,
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: theme.dividerColor,
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.notifications_outlined,
                    size: ResponsiveBreakpoints.iconSizeStandard,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Notifications',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontSize: ResponsiveBreakpoints.textSizeTitle,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'Close',
                  ),
                ],
              ),
            ),

            // Notifications list
            Expanded(
              child: notificationsAsync.when(
                data: (notifications) {
                  if (notifications.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.notifications_none,
                            size: ResponsiveBreakpoints.iconSizeHuge,
                            color: theme.colorScheme.outline,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No notifications',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(8),
                    itemCount: notifications.length,
                    separatorBuilder: (context, index) => Divider(
                      height: 1,
                      color: theme.dividerColor,
                    ),
                    itemBuilder: (context, index) {
                      final notification = notifications[index];
                      final isUnread = !notification.isRead;

                      return ListTile(
                        tileColor: isUnread
                            ? theme.colorScheme.primaryContainer.withOpacity(0.1)
                            : null,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: _getNotificationColor(
                              notification.type,
                              theme,
                            ).withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _getNotificationIcon(notification.type),
                            size: ResponsiveBreakpoints.iconSizeSmall,
                            color: _getNotificationColor(
                              notification.type,
                              theme,
                            ),
                          ),
                        ),
                        title: Text(
                          notification.title,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight:
                                isUnread ? FontWeight.w600 : FontWeight.normal,
                            fontSize: ResponsiveBreakpoints.textSizeBody,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text(
                              notification.body,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontSize: ResponsiveBreakpoints.textSizeSmall,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              timeago.format(notification.createdAt),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.outline,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                        trailing: isUnread
                            ? Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary,
                                  shape: BoxShape.circle,
                                ),
                              )
                            : null,
                        onTap: () async {
                          // Mark as read
                          if (isUnread) {
                            await ref
                                .read(notificationRepositoryProvider)
                                .markAsRead(notification.id);
                          }

                          // Navigate to action URL if available
                          if (notification.actionUrl != null) {
                            Navigator.of(context).pop(); // Close dialog first
                            context.go(notification.actionUrl!);
                          }
                        },
                      );
                    },
                  );
                },
                loading: () => const Center(
                  child: CircularProgressIndicator(),
                ),
                error: (error, stack) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: ResponsiveBreakpoints.iconSizeHuge,
                          color: theme.colorScheme.error,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Failed to load notifications',
                          style: theme.textTheme.titleMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          error.toString(),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Footer with action buttons
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: theme.dividerColor,
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    onPressed: () async {
                      await ref
                          .read(notificationRepositoryProvider)
                          .markAllAsRead();
                    },
                    icon: const Icon(Icons.done_all, size: 18),
                    label: const Text('Mark all read'),
                  ),
                  FilledButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      context.go('/notifications'); // Full page view
                    },
                    child: const Text('View All'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getNotificationIcon(NotificationType type) {
    switch (type) {
      case NotificationType.sold:
      case NotificationType.expired:
        return Icons.shopping_bag_outlined;
      case NotificationType.message:
      case NotificationType.inquiry:
        return Icons.message_outlined;
      case NotificationType.adminWarning:
      case NotificationType.adminSuspension:
      case NotificationType.adminBan:
        return Icons.admin_panel_settings;
      case NotificationType.system:
        return Icons.info_outline;
      default:
        return Icons.notifications_outlined;
    }
  }

  Color _getNotificationColor(NotificationType type, ThemeData theme) {
    switch (type) {
      case NotificationType.sold:
        return const Color(0xFF10B981); // Green
      case NotificationType.expired:
      case NotificationType.expiryWarning:
        return const Color(0xFFF59E0B); // Amber
      case NotificationType.message:
      case NotificationType.inquiry:
        return theme.colorScheme.primary;
      case NotificationType.adminWarning:
        return const Color(0xFFEF4444); // Red
      case NotificationType.adminSuspension:
      case NotificationType.adminBan:
        return const Color(0xFF8B5CF6); // Purple
      case NotificationType.system:
        return theme.colorScheme.primary;
      default:
        return theme.colorScheme.onSurfaceVariant;
    }
  }

}
