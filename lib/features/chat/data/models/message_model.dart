class MessageModel {
  final String id;
  final String conversationId;
  final String senderId;
  final String? text;
  final String messageType;
  final String? mediaUrl;
  final String status;
  final String? replyToId;
  final bool deletedForEveryone;
  final DateTime createdAt;

  const MessageModel({
    required this.id,
    required this.conversationId,
    required this.senderId,
    this.text,
    this.messageType = 'text',
    this.mediaUrl,
    this.status = 'sent',
    this.replyToId,
    this.deletedForEveryone = false,
    required this.createdAt,
  });

  factory MessageModel.fromJson(Map<String, dynamic> j) {
    final sender   = j['senderId'];
    final senderId =
    sender is Map ? sender['_id'] as String : sender as String;

    return MessageModel(
      id: j['_id'] as String,
      conversationId: j['conversationId'] as String,
      senderId: senderId,
      text: j['text'] as String?,
      messageType: j['messageType'] as String? ?? 'text',
      mediaUrl: j['mediaUrl'] as String?,
      status: j['status'] as String? ?? 'sent',
      replyToId: j['replyTo'] as String?,
      deletedForEveryone:
      j['deletedForEveryone'] as bool? ?? false,
      createdAt: j['createdAt'] != null
          ? DateTime.parse(j['createdAt'] as String)
          : DateTime.now(),
    );
  }

  bool get isDeleted => deletedForEveryone;
  bool isMine(String myId) => senderId == myId;

  MessageModel copyWith({
    String? status,
    bool? deletedForEveryone,
  }) =>
      MessageModel(
        id: id,
        conversationId: conversationId,
        senderId: senderId,
        text: text,
        messageType: messageType,
        mediaUrl: mediaUrl,
        status: status ?? this.status,
        replyToId: replyToId,
        deletedForEveryone:
        deletedForEveryone ?? this.deletedForEveryone,
        createdAt: createdAt,
      );
}