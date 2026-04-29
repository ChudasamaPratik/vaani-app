import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../services/api_service.dart';
import '../../../../services/socket_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/models/conversation_model.dart';

class ConversationsNotifier
    extends StateNotifier<AsyncValue<List<ConversationModel>>> {
  ConversationsNotifier(this._ref)
      : super(const AsyncValue.loading()) {
    loadConversations();
    _listenToSocket();
  }

  final Ref _ref;

  Future<void> loadConversations() async {
    try {
      final res =
      await _ref.read(apiServiceProvider).get('/conversations');

      final myId = _ref.read(authProvider).user?.id ?? '';

      final responseData = res.data;
      List<dynamic> rawList = [];

      if (responseData is Map) {
        final data = responseData['data'];
        if (data is Map) {
          // Handle both 'conversations' and 'items' key
          final conversations = data['conversations'] ?? data['items'];
          if (conversations is List) rawList = conversations;
        } else if (data is List) {
          rawList = data;
        }
      }

      final list = rawList
          .map((c) => ConversationModel.fromJson(
        c as Map<String, dynamic>,
        myId,
      ))
          .toList();

      state = AsyncValue.data(list);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  void _listenToSocket() {
    _ref.read(socketServiceProvider).on('receiveMessage', (data) {
      final raw = data as Map<dynamic, dynamic>;
      final message = raw['message'] as Map<dynamic, dynamic>?;
      if (message == null) return;

      final convId = message['conversationId'] as String?;
      final text   = message['text'] as String?;

      state.whenData((list) {
        final updated = list.map((c) {
          if (c.id == convId) {
            return c.copyWith(
              lastMessageText: text,
              lastMessageTime: DateTime.now(),
              unreadCount: c.unreadCount + 1,
            );
          }
          return c;
        }).toList();

        updated.sort((a, b) {
          if (a.lastMessageTime == null) return 1;
          if (b.lastMessageTime == null) return -1;
          return b.lastMessageTime!.compareTo(a.lastMessageTime!);
        });

        state = AsyncValue.data(updated);
      });
    });
  }
}

final conversationsProvider = StateNotifierProvider<ConversationsNotifier,
    AsyncValue<List<ConversationModel>>>(
      (ref) => ConversationsNotifier(ref),
);