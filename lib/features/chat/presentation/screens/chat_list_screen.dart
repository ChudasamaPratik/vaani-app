import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/conversation_model.dart';
import '../providers/conversations_provider.dart';
import '../widgets/vaani_avatar.dart';

class ChatListScreen extends ConsumerWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final convState = ref.watch(conversationsProvider);
    final myId = ref.watch(authProvider).user?.id ?? '';

    return Scaffold(
      backgroundColor: AppColors.appBg,
      appBar: AppBar(
        title: const Text('Vaani'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.push('/new-chat'),
            tooltip: 'New Chat',
          ),
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => context.push('/profile'),
            tooltip: 'Profile',
          ),
        ],
      ),
      body: convState.when(
        loading: () => const Center(
          child: CircularProgressIndicator(
            color: AppColors.sentBubble,
          ),
        ),
        error: (e, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.wifi_off,
                  size: 48, color: AppColors.textMuted),
              const SizedBox(height: 12),
              Text(
                '$e',
                style:
                const TextStyle(color: AppColors.textMuted),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref
                    .read(conversationsProvider.notifier)
                    .loadConversations(),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (conversations) {
          if (conversations.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.chat_bubble_outline,
                      size: 64, color: AppColors.inputBorder),
                  const SizedBox(height: 16),
                  const Text(
                    'No conversations yet.',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontFamily: 'Nunito',
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () => context.push('/new-chat'),
                    child: const Text(
                      'Start a new chat',
                      style: TextStyle(
                        color: AppColors.sentBubble,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Nunito',
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            color: AppColors.sentBubble,
            onRefresh: () => ref
                .read(conversationsProvider.notifier)
                .loadConversations(),
            child: ListView.separated(
              itemCount: conversations.length,
              separatorBuilder: (_, __) => const Divider(
                height: 1,
                color: AppColors.chatBg,
                indent: 72,
              ),
              itemBuilder: (context, index) {
                final conv = conversations[index];
                return _ChatListTile(
                  conversation: conv,
                  myId: myId,
                  onTap: () => context.push('/chat/${conv.id}'),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

// ── Chat List Tile ────────────────────────────────────────────

class _ChatListTile extends StatelessWidget {
  final ConversationModel conversation;
  final String myId;
  final VoidCallback onTap;

  const _ChatListTile({
    required this.conversation,
    required this.myId,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final other     = conversation.otherUser(myId);
    final hasUnread = conversation.unreadCount > 0;
    final timestamp = conversation.lastMessageTime;

    return ListTile(
      onTap: onTap,
      contentPadding:
      const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: VaaniAvatar(
        url: other.profilePhoto,
        name: other.displayName ?? other.username,
        isOnline: other.isOnline,
        size: 52,
      ),
      title: Text(
        other.displayName ?? other.username,
        style: const TextStyle(
          fontFamily: 'Nunito',
          fontWeight: FontWeight.w700,
          fontSize: 15,
          color: AppColors.textPrimary,
        ),
      ),
      subtitle: conversation.lastMessageText != null
          ? Text(
        conversation.lastMessageText!,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: 'Nunito',
          fontSize: 13,
          color: hasUnread
              ? AppColors.textPrimary
              : AppColors.textMuted,
          fontWeight: hasUnread
              ? FontWeight.w600
              : FontWeight.w400,
        ),
      )
          : null,
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (timestamp != null)
            Text(
              _formatTimestamp(timestamp),
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 11,
                color: hasUnread
                    ? AppColors.sentBubble
                    : AppColors.textMuted,
              ),
            ),
          if (hasUnread) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.unreadBadge,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                conversation.unreadCount > 99
                    ? '99+'
                    : '${conversation.unreadCount}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Nunito',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatTimestamp(DateTime dt) {
    final now  = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inDays == 0) return DateFormat.jm().format(dt);
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7)  return DateFormat.EEEE().format(dt);
    return DateFormat('dd/MM/yy').format(dt);
  }
}