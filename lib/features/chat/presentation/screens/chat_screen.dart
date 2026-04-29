import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../services/socket_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/message_model.dart';
import '../providers/chat_provider.dart';
import '../providers/conversations_provider.dart';
import '../widgets/message_bubble.dart';
import '../widgets/message_input_bar.dart';
import '../widgets/typing_indicator.dart';
import '../widgets/vaani_avatar.dart';

class ChatScreen extends ConsumerStatefulWidget {
  final String conversationId;
  const ChatScreen({super.key, required this.conversationId});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _showTyping = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _listenTyping();
    _listenForceLogout();
  }

  void _listenTyping() {
    ref.read(socketServiceProvider).on('showTyping', (data) {
      final d = data as Map<dynamic, dynamic>;
      if (d['conversationId'] == widget.conversationId) {
        setState(() => _showTyping = true);
      }
    });
    ref.read(socketServiceProvider).on('hideTyping', (data) {
      final d = data as Map<dynamic, dynamic>;
      if (d['conversationId'] == widget.conversationId) {
        setState(() => _showTyping = false);
      }
    });
  }

  void _listenForceLogout() {
    ref.read(socketServiceProvider).on('forceLogout', (_) async {
      await ref.read(authProvider.notifier).logout();
      if (mounted) context.go('/login');
    });
  }

  void _onScroll() {
    // Load more when scrolled to top
    if (_scrollController.position.pixels == 0) {
      ref
          .read(chatProviderFamily(widget.conversationId).notifier)
          .loadMessages(loadMore: true);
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

  @override
  void dispose() {
    _scrollController.dispose();
    ref.read(socketServiceProvider).off('showTyping');
    ref.read(socketServiceProvider).off('hideTyping');
    ref.read(socketServiceProvider).off('forceLogout');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final myId         = ref.watch(authProvider).user?.id ?? '';
    final messagesState =
    ref.watch(chatProviderFamily(widget.conversationId));

    // Get other user info for app bar
    final convState = ref.watch(conversationsProvider);
    final conv = convState.whenOrNull(
      data: (list) {
        try {
          return list.firstWhere(
                  (c) => c.id == widget.conversationId);
        } catch (_) {
          return null;
        }
      },
    );
    final otherUser = conv?.otherUser(myId);

    return Scaffold(
      backgroundColor: AppColors.chatBg,
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            if (otherUser != null)
              VaaniAvatar(
                url: otherUser.profilePhoto,
                name: otherUser.displayName ?? otherUser.username,
                isOnline: otherUser.isOnline,
                size: 38,
              ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  otherUser?.displayName ??
                      otherUser?.username ??
                      '...',
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (otherUser?.isOnline == true)
                  const Text(
                    'online',
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 12,
                      color: Color(0xFFB8F5D0),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Messages list
          Expanded(
            child: messagesState.when(
              loading: () => const Center(
                child: CircularProgressIndicator(
                    color: AppColors.sentBubble),
              ),
              error: (e, _) => Center(child: Text('$e')),
              data: (messages) {
                WidgetsBinding.instance.addPostFrameCallback(
                        (_) => _scrollToBottom());

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  itemCount:
                  messages.length + (_showTyping ? 1 : 0),
                  itemBuilder: (context, index) {
                    // Typing indicator at the bottom
                    if (index == messages.length && _showTyping) {
                      return const Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: EdgeInsets.only(bottom: 8),
                          child: TypingIndicator(),
                        ),
                      );
                    }

                    final msg = messages[index];

                    // Date separator
                    final showDate = index == 0 ||
                        !_isSameDay(
                          messages[index - 1].createdAt,
                          msg.createdAt,
                        );

                    return Column(
                      children: [
                        if (showDate)
                          _DateSeparator(date: msg.createdAt),
                        MessageBubble(
                          message: msg,
                          isMine: msg.isMine(myId),
                          onLongPress: () =>
                              _showMessageOptions(
                                  context, msg, myId),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),

          // Input bar
          MessageInputBar(
            conversationId: widget.conversationId,
            onSend: (text) {
              ref
                  .read(chatProviderFamily(widget.conversationId)
                  .notifier)
                  .sendMessage(text);
              Future.delayed(
                const Duration(milliseconds: 100),
                _scrollToBottom,
              );
            },
          ),
        ],
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year &&
          a.month == b.month &&
          a.day == b.day;

  void _showMessageOptions(
      BuildContext context, MessageModel msg, String myId) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius:
        BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.inputBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),
            if (msg.text != null && !msg.isDeleted)
              ListTile(
                leading: const Icon(Icons.copy_outlined),
                title: const Text('Copy'),
                onTap: () {
                  Clipboard.setData(
                      ClipboardData(text: msg.text!));
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Copied to clipboard')),
                  );
                },
              ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Delete for me'),
              onTap: () {
                Navigator.pop(context);
                ref
                    .read(chatProviderFamily(
                    widget.conversationId)
                    .notifier)
                    .deleteForMe(msg.id);
              },
            ),
            if (msg.isMine(myId) && !msg.isDeleted)
              ListTile(
                leading: const Icon(Icons.delete_sweep_outlined,
                    color: AppColors.error),
                title: const Text(
                  'Delete for everyone',
                  style: TextStyle(color: AppColors.error),
                ),
                onTap: () {
                  Navigator.pop(context);
                  ref
                      .read(chatProviderFamily(
                      widget.conversationId)
                      .notifier)
                      .deleteForEveryone(msg.id);
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

// ── Date Separator ────────────────────────────────────────────

class _DateSeparator extends StatelessWidget {
  final DateTime date;
  const _DateSeparator({required this.date});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    String label;
    if (_isSameDay(date, now)) {
      label = 'Today';
    } else if (_isSameDay(
        date, now.subtract(const Duration(days: 1)))) {
      label = 'Yesterday';
    } else {
      label = DateFormat('MMMM d, y').format(date);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.inputBorder.withOpacity(0.5),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: 'Nunito',
              fontSize: 12,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year &&
          a.month == b.month &&
          a.day == b.day;
}