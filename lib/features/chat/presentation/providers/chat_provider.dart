import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../services/api_service.dart';
import '../../../../services/socket_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/message_model.dart';

const _uuid = Uuid();

class ChatNotifier
    extends StateNotifier<AsyncValue<List<MessageModel>>> {
  ChatNotifier(this._ref, this.conversationId)
      : super(const AsyncValue.loading()) {
    loadMessages();
    _joinRoom();
    _listenToMessages();
  }

  final Ref _ref;
  final String conversationId;
  int _currentPage = 1;
  bool _hasMore = true;
  bool _isLoadingMore = false;

  void _joinRoom() {
    print('🚪 Joining room: $conversationId'); // ADD
    _ref.read(socketServiceProvider).joinConversation(conversationId);
  }

  void _listenToMessages() {
    // Remove old listeners first to avoid duplicates
    _ref.read(socketServiceProvider).off('receiveMessage');
    _ref.read(socketServiceProvider).off('messageReadAck');
    _ref.read(socketServiceProvider).off('messageDeliveredAck');
    _ref.read(socketServiceProvider).off('messageDeleted');

    // New message received
    _ref.read(socketServiceProvider).on('receiveMessage', (data) {
      print('📩 receiveMessage event: $data'); // ADD
      try {
        final raw = data as Map<dynamic, dynamic>;
        final msgMap = Map<String, dynamic>.from(
            raw['message'] as Map<dynamic, dynamic>);
        final msg = MessageModel.fromJson(msgMap);

        if (msg.conversationId == conversationId) {
          state.whenData((list) {
            final clientId = raw['clientMessageId'] as String?;
            List<MessageModel> updated;
            if (clientId != null) {
              // Replace optimistic message
              updated = list
                  .map((m) => m.id == clientId ? msg : m)
                  .toList();
            } else {
              // Check not already in list
              final exists = list.any((m) => m.id == msg.id);
              updated = exists ? list : [...list, msg];
            }
            state = AsyncValue.data(updated);
          });
          // Auto mark as read
          _ref.read(socketServiceProvider)
              .markRead(msg.id, conversationId);
        }
      } catch (e) {
        print('receiveMessage error: $e');
      }
    });

    // Read receipt
    _ref.read(socketServiceProvider).on('messageReadAck', (data) {
      print('✅ messageReadAck: $data'); // ADD
      try {
        final raw   = data as Map<dynamic, dynamic>;
        final msgId = raw['messageId'] as String?;
        if (msgId == null) return;
        state.whenData((list) {
          state = AsyncValue.data(
            list.map((m) =>
            m.id == msgId ? m.copyWith(status: 'read') : m)
                .toList(),
          );
        });
      } catch (e) {
        print('messageReadAck error: $e');
      }
    });

    // Delivery receipt
    _ref.read(socketServiceProvider).on('messageDeliveredAck', (data) {
      print('📬 messageDeliveredAck: $data'); // ADD
      try {
        final raw   = data as Map<dynamic, dynamic>;
        final msgId = raw['messageId'] as String?;
        if (msgId == null) return;
        state.whenData((list) {
          state = AsyncValue.data(
            list.map((m) => m.id == msgId && m.status == 'sent'
                ? m.copyWith(status: 'delivered')
                : m)
                .toList(),
          );
        });
      } catch (e) {
        print('messageDeliveredAck error: $e');
      }
    });

    // Message deleted
    _ref.read(socketServiceProvider).on('messageDeleted', (data) {
      try {
        final raw   = data as Map<dynamic, dynamic>;
        final msgId = raw['messageId'] as String?;
        if (msgId == null) return;
        state.whenData((list) {
          state = AsyncValue.data(
            list.map((m) => m.id == msgId
                ? m.copyWith(deletedForEveryone: true)
                : m)
                .toList(),
          );
        });
      } catch (e) {
        print('messageDeleted error: $e');
      }
    });
  }

  Future<void> loadMessages({bool loadMore = false}) async {
    if (loadMore) {
      if (_isLoadingMore || !_hasMore) return;
      _isLoadingMore = true;
      _currentPage++;
    }

    try {
      final res = await _ref.read(apiServiceProvider).get(
        '/conversations/$conversationId/messages',
        queryParameters: {'page': _currentPage, 'limit': 30},
      );

      final data = res.data['data'] as Map<String, dynamic>;

      // Backend returns 'items'
      final rawMessages = data['items'] as List<dynamic>? ?? [];

      final msgs = rawMessages
          .map((m) => MessageModel.fromJson(m as Map<String, dynamic>))
          .toList()
          .reversed
          .toList();

      _hasMore = data['hasMore'] as bool? ?? false;

      if (loadMore) {
        state.whenData((existing) {
          state = AsyncValue.data([...msgs, ...existing]);
        });
        _isLoadingMore = false;
      } else {
        state = AsyncValue.data(msgs);
      }
    } catch (e, st) {
      print('Load messages error: $e');
      if (!loadMore) state = AsyncValue.error(e, st);
      _isLoadingMore = false;
    }
  }

  void sendMessage(String text) {
    final myId     = _ref.read(authProvider).user?.id ?? '';
    final clientId = _uuid.v4();

    // Optimistic: show immediately with 'sending' status
    final tempMsg = MessageModel(
      id: clientId,
      conversationId: conversationId,
      senderId: myId,
      text: text,
      status: 'sending',
      createdAt: DateTime.now(),
    );

    state.whenData((list) {
      state = AsyncValue.data([...list, tempMsg]);
    });

    _ref.read(socketServiceProvider).sendMessage(
      conversationId,
      text,
      clientMessageId: clientId,
    );
  }

  Future<void> deleteForMe(String messageId) async {
    try {
      await _ref
          .read(apiServiceProvider)
          .delete('/messages/$messageId/me');
      state.whenData((list) {
        state = AsyncValue.data(
          list.where((m) => m.id != messageId).toList(),
        );
      });
    } catch (_) {}
  }

  Future<void> deleteForEveryone(String messageId) async {
    try {
      await _ref
          .read(apiServiceProvider)
          .delete('/messages/$messageId/everyone');
      state.whenData((list) {
        state = AsyncValue.data(
          list
              .map((m) => m.id == messageId
              ? m.copyWith(deletedForEveryone: true)
              : m)
              .toList(),
        );
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _ref
        .read(socketServiceProvider)
        .leaveConversation(conversationId);
    _ref.read(socketServiceProvider).off('receiveMessage');
    _ref.read(socketServiceProvider).off('messageReadAck');
    _ref.read(socketServiceProvider).off('messageDeliveredAck');
    _ref.read(socketServiceProvider).off('messageDeleted');
    super.dispose();
  }
}

final chatProviderFamily = StateNotifierProvider.family<ChatNotifier,
    AsyncValue<List<MessageModel>>, String>(
      (ref, conversationId) => ChatNotifier(ref, conversationId),
);