import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../application/providers/app_providers.dart';
import '../../../application/providers/admin_reports_provider.dart';
import '../../../application/notifiers/message_notifier.dart';
import '../../../domain/entities/message.dart';
import '../../../domain/entities/crop.dart';
import '../../../core/utils/currency_formatter.dart';
import 'package:timeago/timeago.dart' as timeago;

class ChatScreen extends ConsumerStatefulWidget {
  final String conversationId;

  const ChatScreen({super.key, required this.conversationId});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  final List<Map<String, dynamic>> _pendingMessages = [];
  bool _hasPrefilledMessage = false;
  bool _isSending = false;
  Timer? _typingDebounce;

  @override
  void initState() {
    super.initState();
    _messageController.addListener(() {
      setState(() {}); // Rebuild to update button state
      _onTyping(); // Trigger typing indicator
    });
    // Mark messages as read when opening chat
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _markAsRead();
      _prefillMessageIfNew();
    });
  }

  void _prefillMessageIfNew() async {
    if (_hasPrefilledMessage) return;
    
    // Check if this is a new conversation (no messages yet)
    final messagesAsync = ref.read(messagesProvider(widget.conversationId));
    final messages = messagesAsync.value ?? [];
    
    if (messages.isEmpty) {
      // Get conversation to extract crop name
      final conversationAsync = ref.read(conversationProvider(widget.conversationId));
      final conversation = conversationAsync.value;
      
      if (conversation is Conversation && conversation.cropName != null) {
        setState(() {
          _messageController.text = "Hi! I'm interested in your ${conversation.cropName}. Is it still available?";
          _hasPrefilledMessage = true;
        });
      }
    }
  }

  @override
  void dispose() {
    _typingDebounce?.cancel();
    _clearTypingIndicator(); // Clear on dispose (must be before controllers)
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  /// Called when user types - sets typing indicator
  void _onTyping() {
    final userAsync = ref.read(currentUserProvider);
    final user = userAsync.value;
    if (user == null || _messageController.text.isEmpty) {
      _clearTypingIndicator();
      return;
    }

    // Set typing indicator
    final messageRepo = ref.read(messageRepositoryProvider);
    messageRepo.setTyping(widget.conversationId, user.id, true);

    // Debounce - clear after 3 seconds of no typing
    _typingDebounce?.cancel();
    _typingDebounce = Timer(const Duration(seconds: 3), () {
      _clearTypingIndicator();
    });
  }

  /// Clear typing indicator for current user
  void _clearTypingIndicator() {
    final userAsync = ref.read(currentUserProvider);
    final user = userAsync.value;
    if (user != null) {
      final messageRepo = ref.read(messageRepositoryProvider);
      messageRepo.setTyping(widget.conversationId, user.id, false);
    }
  }

  void _markAsRead() {
    final userAsync = ref.read(currentUserProvider);
    final user = userAsync.value;
    if (user != null) {
      ref.read(messageNotifierProvider).markAsRead(
            conversationId: widget.conversationId,
            userId: user.id,
          );
      // Also unarchive when opening chat (WhatsApp/Messenger behavior)
      _unarchiveIfNeeded(user.id);
    }
  }

  void _unarchiveIfNeeded(String userId) async {
    try {
      final conversationAsync = ref.read(conversationProvider(widget.conversationId));
      final conversation = conversationAsync.value;
      
      if (conversation is Conversation && conversation.isArchived) {
        // Silently unarchive in background
        await ref.read(messageNotifierProvider).archiveConversation(
          conversationId: widget.conversationId,
          userId: userId,
          isArchived: false,
        );
      }
    } catch (e) {
      // Silent fail - don't disrupt user experience
      print('Failed to unarchive: $e');
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    final userAsync = ref.read(currentUserProvider);
    final user = userAsync.value;
    if (user == null) return;

    setState(() {
      _isSending = true;
    });

    // Create pending message
    final tempId = 'temp-${DateTime.now().millisecondsSinceEpoch}';
    final pendingMessage = {
      'id': tempId,
      'text': text,
      'senderId': user.id,
      'createdAt': DateTime.now(),
    };

    // Add to pending list and clear input
    setState(() {
      _pendingMessages.add(pendingMessage);
    });
    _messageController.clear();

    // Scroll to bottom to show pending message
    Future.delayed(const Duration(milliseconds: 100), _scrollToBottom);

    try {
      await ref.read(messageNotifierProvider).sendMessage(
            conversationId: widget.conversationId,
            senderId: user.id,
            messageText: text,
          );

      // Remove from pending on success
      if (mounted) {
        setState(() {
          _pendingMessages.removeWhere((m) => m['id'] == tempId);
        });
        
        // Refresh messages provider to show the real message immediately
        ref.invalidate(messagesProvider(widget.conversationId));
      }

      // Scroll to bottom after a brief delay to ensure new message is rendered
      Future.delayed(const Duration(milliseconds: 150), _scrollToBottom);
    } catch (e) {
      // Remove from pending on error
      if (mounted) {
        setState(() {
          _pendingMessages.removeWhere((m) => m['id'] == tempId);
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Message failed to send'),
            backgroundColor: Colors.red,
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: () {
                _messageController.text = text;
                _sendMessage();
              },
            ),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  /// Archive or unarchive conversation
  void _handleArchiveConversation(Conversation conversation) async {
    final userAsync = ref.read(currentUserProvider);
    final user = userAsync.value;
    if (user == null) return;

    try {
      final notifier = ref.read(messageNotifierProvider);
      await notifier.archiveConversation(
        conversationId: conversation.id,
        userId: user.id,
        isArchived: !conversation.isArchived,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              conversation.isArchived
                  ? 'Conversation unarchived'
                  : 'Conversation archived',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
        
        // Navigate back if archiving
        if (!conversation.isArchived) {
          context.pop();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Show delete confirmation dialog
  void _showDeleteConfirmation(Conversation conversation) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Conversation?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Delete conversation with ${conversation.otherUserName ?? 'this user'}?',
            ),
            const SizedBox(height: 12),
            const Text(
              'This will only delete the conversation for you. The other person will still have it.',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              final userAsync = ref.read(currentUserProvider);
              final user = userAsync.value;
              if (user == null) return;

              try {
                final notifier = ref.read(messageNotifierProvider);
                await notifier.deleteConversationForMe(
                  conversationId: conversation.id,
                  userId: user.id,
                );

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Conversation deleted'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                  context.pop();
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  /// Show block confirmation dialog
  void _showBlockConfirmation(Conversation conversation) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.block, color: Colors.red),
            SizedBox(width: 12),
            Text('Block User?'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Block ${conversation.otherUserName ?? 'this user'}?',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            const Text(
              'They will no longer be able to message you. This action is silent - they won\'t be notified.',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              final userAsync = ref.read(currentUserProvider);
              final user = userAsync.value;
              if (user == null) return;

              final otherUserId = conversation.buyerId == user.id
                  ? conversation.farmerId
                  : conversation.buyerId;

              try {
                final notifier = ref.read(messageNotifierProvider);
                await notifier.blockUser(
                  blockerId: user.id,
                  blockedId: otherUserId,
                  reason: 'Blocked from chat',
                );

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('User blocked'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                  context.pop();
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Block'),
          ),
        ],
      ),
    );
  }

  void _showReportListingDialog(BuildContext context, Conversation conversation) async {
    String? selectedReason;
    final reasons = [
      'Misleading information',
      'Scam or fraud',
      'Already sold',
      'Duplicate listing',
      'Inappropriate content',
      'Other',
    ];

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.flag, color: Colors.red),
              SizedBox(width: 12),
              Text('Report Listing'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Report "${conversation.cropName ?? 'this listing'}"',
                style: const TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 16),
              const Text(
                'Select a reason:',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              ...reasons.map((reason) => RadioListTile<String>(
                    title: Text(reason, style: const TextStyle(fontSize: 14)),
                    value: reason,
                    groupValue: selectedReason,
                    onChanged: (value) {
                      setState(() {
                        selectedReason = value;
                      });
                    },
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                  )),
            ],
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: selectedReason == null
                  ? null
                  : () async {
                      Navigator.pop(dialogContext);
                      try {
                        final reportsRepo = ref.read(reportsRepositoryProvider);
                        final currentUser = ref.read(currentUserProvider).value;
                        if (currentUser != null && conversation.cropId != null) {
                          await reportsRepo.create(
                            cropId: conversation.cropId!,
                            reporterId: currentUser.id,
                            reason: selectedReason!,
                          );
                        }
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Row(
                                children: [
                                  Icon(Icons.check_circle, color: Colors.white),
                                  SizedBox(width: 12),
                                  Text('Report submitted. Thank you!'),
                                ],
                              ),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error: $e'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              child: const Text('Submit Report'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final messagesAsync = ref.watch(messagesProvider(widget.conversationId));
    final conversationAsync = ref.watch(conversationProvider(widget.conversationId));
    final userAsync = ref.watch(currentUserProvider);
    final user = userAsync.value;

    return Scaffold(
      appBar: AppBar(
        title: conversationAsync.when(
          data: (conversation) {
            final conv = conversation as Conversation;
            final title = conv.otherUserName ?? 'Chat';
            final subtitle = conv.cropName != null ? ' • ${conv.cropName}' : '';
            return Text('$title$subtitle', overflow: TextOverflow.ellipsis);
          },
          loading: () => const Text('Chat'),
          error: (_, __) => const Text('Chat'),
        ),
        actions: [
          // View crop button
          conversationAsync.when(
            data: (conversation) {
              final conv = conversation as Conversation;
              if (conv.cropId != null) {
                return IconButton(
                  icon: const Icon(Icons.agriculture),
                  tooltip: 'View Crop',
                  onPressed: () => context.push('/crop/${conv.cropId}'),
                );
              }
              return const SizedBox.shrink();
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          // More options menu
          conversationAsync.when(
            data: (conversation) {
              final conv = conversation as Conversation;
              final userAsync = ref.watch(currentUserProvider);
              
              return PopupMenuButton<String>(
                tooltip: 'More options',
                onSelected: (value) {
                  if (value == 'report') {
                    _showReportListingDialog(context, conv);
                  } else if (value == 'archive') {
                    _handleArchiveConversation(conv);
                  } else if (value == 'delete') {
                    _showDeleteConfirmation(conv);
                  } else if (value == 'block') {
                    _showBlockConfirmation(conv);
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'archive',
                    child: Row(
                      children: [
                        Icon(
                          conv.isArchived ? Icons.unarchive : Icons.archive,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Text(conv.isArchived ? 'Unarchive' : 'Archive'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_outline, size: 20),
                        SizedBox(width: 12),
                        Text('Delete for Me'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'block',
                    child: Row(
                      children: [
                        Icon(Icons.block, size: 20, color: Colors.red),
                        SizedBox(width: 12),
                        Text('Block User'),
                      ],
                    ),
                  ),
                  if (conv.cropId != null) const PopupMenuDivider(),
                  if (conv.cropId != null)
                    const PopupMenuItem(
                      value: 'report',
                      child: Row(
                        children: [
                          Icon(Icons.flag, size: 20, color: Colors.red),
                          SizedBox(width: 12),
                          Text('Report Listing'),
                        ],
                      ),
                    ),
                ],
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Crop Context Card (Facebook Marketplace style)
          conversationAsync.when(
            data: (conversation) {
              final conv = conversation as Conversation;
              if (conv.cropId != null) {
                return _CropContextCard(cropId: conv.cropId!);
              }
              return const SizedBox.shrink();
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          // Trust & Safety Banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.amber[50],
              border: Border(
                bottom: BorderSide(color: Colors.amber[200]!, width: 1),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.security, color: Colors.orange[700], size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Safety: Meet in public, verify quality before payment',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.orange[900],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Messages list
          Expanded(
            child: messagesAsync.when(
              data: (messages) {
                if (messages.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline,
                          size: 80,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No messages yet',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Start the conversation!',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  );
                }

                // Auto-scroll to bottom after build
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _scrollToBottom();
                });

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16),
                  itemCount: messages.length + _pendingMessages.length,
                  itemBuilder: (context, index) {
                    // Show real messages first
                    if (index < messages.length) {
                      final message = messages[index] as Message;
                      final isMe = message.senderId == user?.id;
                      final showDate = index == 0 ||
                          !_isSameDay(
                            message.createdAt,
                            (messages[index - 1] as Message).createdAt,
                          );

                      return Column(
                        children: [
                          if (showDate) _DateDivider(date: message.createdAt),
                          _MessageBubble(
                            message: message,
                            isMe: isMe,
                          ),
                        ],
                      );
                    }

                    // Show pending messages at the end
                    final pendingIndex = index - messages.length;
                    final pending = _pendingMessages[pendingIndex];
                    return Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8, left: 60),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .primaryContainer
                              .withOpacity(0.5),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                pending['text'],
                                style: TextStyle(
                                  color: Colors.grey[700],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Colors.grey[600]!,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 60, color: Colors.red),
                    const SizedBox(height: 16),
                    Text('Error: $error'),
                  ],
                ),
              ),
            ),
          ),

          // Typing indicator
          Consumer(
            builder: (context, ref, _) {
              final typingUsersAsync = ref.watch(typingIndicatorsProvider(widget.conversationId));
              return typingUsersAsync.when(
                data: (typingUsers) {
                  if (typingUsers.isEmpty) return const SizedBox.shrink();
                  
                  // Get conversation to show other user's name
                  final conversationAsync = ref.watch(conversationProvider(widget.conversationId));
                  final conversation = conversationAsync.value;
                  final otherUserName = conversation is Conversation 
                      ? (conversation.otherUserName ?? 'Someone')
                      : 'Someone';
                  
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 12,
                          backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.2),
                          child: Text(
                            otherUserName.substring(0, 1).toUpperCase(),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '$otherUserName is typing',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[600],
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                        const SizedBox(width: 4),
                        _TypingDots(),
                      ],
                    ),
                  );
                },
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
              );
            },
          ),

          // Message input
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                      ),
                      maxLines: null,
                      textCapitalization: TextCapitalization.sentences,
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _isSending || _messageController.text.trim().isEmpty ? null : _sendMessage,
                    icon: _isSending
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}

class _DateDivider extends StatelessWidget {
  final DateTime date;

  const _DateDivider({required this.date});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isToday = now.year == date.year &&
        now.month == date.month &&
        now.day == date.day;

    final yesterday = now.subtract(const Duration(days: 1));
    final isYesterday = yesterday.year == date.year &&
        yesterday.month == date.month &&
        yesterday.day == date.day;

    String text;
    if (isToday) {
      text = 'Today';
    } else if (isYesterday) {
      text = 'Yesterday';
    } else {
      text = DateFormat('MMM dd, yyyy').format(date);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          Expanded(child: Divider(color: Colors.grey[300])),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                  ),
            ),
          ),
          Expanded(child: Divider(color: Colors.grey[300])),
        ],
      ),
    );
  }
}

class _MessageBubble extends ConsumerWidget {
  final Message message;
  final bool isMe;

  const _MessageBubble({
    required this.message,
    required this.isMe,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment:
            isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) ...[
            CircleAvatar(
              radius: 18,
              backgroundColor: Theme.of(context).colorScheme.primary,
              child: Text(
                message.senderName?.substring(0, 1).toUpperCase() ?? 'U',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Flexible(
            child: GestureDetector(
              onLongPress: () {
                HapticFeedback.mediumImpact();
                _showMessageOptions(context, message, isMe);
              },
              child: Container(
                padding: const EdgeInsets.all(12),
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.7,
                ),
                decoration: BoxDecoration(
                  color: isMe
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(20),
                    topRight: const Radius.circular(20),
                    bottomLeft: Radius.circular(isMe ? 20 : 4),
                    bottomRight: Radius.circular(isMe ? 4 : 20),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message.messageText,
                    style: TextStyle(
                      color: isMe ? Colors.white : Colors.black87,
                      fontSize: 15,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        DateFormat('HH:mm').format(message.createdAt),
                        style: TextStyle(
                          fontSize: 11,
                          color: isMe
                              ? Colors.white.withOpacity(0.8)
                              : Colors.grey[600],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (isMe) ...[
                        const SizedBox(width: 4),
                        Icon(
                          message.isRead
                              ? Icons.done_all_rounded
                              : Icons.check_rounded,
                          size: 16,
                          color: message.isRead
                              ? Colors.lightBlue[200]
                              : Colors.white.withOpacity(0.8),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            ),
          ),
          if (isMe) const SizedBox(width: 8),
        ],
      ),
    );
  }

  void _showMessageOptions(BuildContext context, Message message, bool isMe) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.copy),
              title: const Text('Copy Message'),
              onTap: () {
                Clipboard.setData(ClipboardData(text: message.messageText));
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Message copied to clipboard'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
            ),
            if (isMe)
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text('Delete Message', style: TextStyle(color: Colors.red)),
                onTap: () async {
                  Navigator.pop(context);
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Delete Message?'),
                      content: const Text('This will delete the message for everyone. This action cannot be undone.'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Cancel'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(context, true),
                          style: TextButton.styleFrom(foregroundColor: Colors.red),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );

                  if (confirm == true && context.mounted) {
                    // TODO: Implement message deletion in repository
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Message deletion not yet implemented'),
                        backgroundColor: Colors.orange,
                      ),
                    );
                  }
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// Crop Context Card - Shows listing being discussed (Facebook Marketplace style)
class _CropContextCard extends ConsumerWidget {
  final String cropId;

  const _CropContextCard({required this.cropId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cropAsync = ref.watch(cropProvider(cropId));

    return cropAsync.when(
      data: (crop) => InkWell(
        onTap: () => context.push('/crop/$cropId'),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: Border(
              bottom: BorderSide(color: Colors.grey[300]!),
            ),
          ),
          child: Row(
            children: [
              // Crop Image
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: 64,
                  height: 64,
                  color: Colors.grey[200],
                  child: crop.primaryImageUrl.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: crop.primaryImageUrl,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => const Center(
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          errorWidget: (context, url, error) => Icon(
                            Icons.agriculture,
                            color: Colors.grey[400],
                            size: 32,
                          ),
                        )
                      : Icon(
                          Icons.agriculture,
                          color: Colors.grey[400],
                          size: 32,
                        ),
                ),
              ),
              const SizedBox(width: 12),
              // Crop Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      crop.cropName,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      CurrencyFormatter.formatWithUnit(crop.price, crop.unit.displayName),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: crop.status == ListingStatus.available
                                ? Colors.green[50]
                                : Colors.grey[200],
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: crop.status == ListingStatus.available
                                  ? Colors.green[300]!
                                  : Colors.grey[400]!,
                              width: 1,
                            ),
                          ),
                          child: Text(
                            crop.status.value.toUpperCase(),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: crop.status == ListingStatus.available
                                  ? Colors.green[700]
                                  : Colors.grey[700],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(Icons.location_on, size: 12, color: Colors.grey[500]),
                        const SizedBox(width: 2),
                        Expanded(
                          child: Text(
                            crop.locationCounty,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[600],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: Colors.grey[400]),
            ],
          ),
        ),
      ),
      loading: () => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border(
            bottom: BorderSide(color: Colors.grey[300]!),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 16,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 14,
                    width: 100,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}

/// Animated typing dots widget
class _TypingDots extends StatefulWidget {
  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (index) {
            final delay = index * 0.2;
            final opacity = ((_controller.value + delay) % 1.0) < 0.5 ? 1.0 : 0.3;
            
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Opacity(
                opacity: opacity,
                child: Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[600],
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
