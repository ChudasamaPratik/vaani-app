import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

final socketServiceProvider =
Provider<SocketService>((ref) => SocketService());

class SocketService {
  io.Socket? _socket;

  static String get socketUrl =>
      dotenv.env['SOCKET_URL'] ?? 'http://10.0.2.2:5000';

  void connect(String accessToken) {
    print('🔌 Connecting socket to: $socketUrl');  // ADD
    print('🔌 Token: $accessToken');
    _socket = io.io(
      socketUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': accessToken})
          .enableAutoConnect()
          .enableReconnection()
          .setReconnectionAttempts(5)
          .setReconnectionDelay(2000)
          .build(),
    );

    _socket!.connect();

    _socket!.onConnect((_) {
      print('🔌 Socket connected: ${_socket!.id}');
    });

    _socket!.onDisconnect((_) {
      print('🔌 Socket disconnected');
    });

    _socket!.onConnectError((data) {
      print('🔌 Socket error: $data');
    });

    _startHeartbeat();
  }

  void _startHeartbeat() {
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 30));
      if (_socket?.connected == true) emit('heartbeat', {});
      return _socket?.connected == true;
    });
  }

  void emit(String event, dynamic data) => _socket?.emit(event, data);

  void on(String event, Function(dynamic) handler) =>
      _socket?.on(event, handler);

  void off(String event) => _socket?.off(event);

  void joinConversation(String id) =>
      emit('joinConversation', {'conversationId': id});

  void leaveConversation(String id) =>
      emit('leaveConversation', {'conversationId': id});

  void sendMessage(
      String convId,
      String text, {
        String? replyTo,
        String? clientMessageId,
      }) =>
      emit('sendMessage', {
        'conversationId': convId,
        'text': text,
        'messageType': 'text',
        if (replyTo != null) 'replyTo': replyTo,
        if (clientMessageId != null) 'clientMessageId': clientMessageId,
      });

  void startTyping(String convId) =>
      emit('typing', {'conversationId': convId});

  void stopTyping(String convId) =>
      emit('stopTyping', {'conversationId': convId});

  void markRead(String msgId, String convId) =>
      emit('messageRead', {'messageId': msgId, 'conversationId': convId});

  void disconnect() => _socket?.disconnect();

  bool get isConnected => _socket?.connected ?? false;
}