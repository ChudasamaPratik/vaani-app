import '../../../auth/data/models/user_model.dart';

class ConversationModel {
  final String id;
  final List<UserModel> participants;
  final String? lastMessageText;
  final DateTime? lastMessageTime;
  final int unreadCount;
  final bool isMuted;
  final bool isGroup;

  const ConversationModel({
    required this.id,
    required this.participants,
    this.lastMessageText,
    this.lastMessageTime,
    this.unreadCount = 0,
    this.isMuted = false,
    this.isGroup = false,
  });

  factory ConversationModel.fromJson(
      Map<String, dynamic> j,
      String myId,
      ) {
    final rawParticipants = j['participants'] as List<dynamic>? ?? [];
    final participants = rawParticipants
        .map((p) => UserModel.fromJson(p as Map<String, dynamic>))
        .toList();

    // unreadCount is a Map in DB: { userId: count }
    final unreadMap =
        j['unreadCount'] as Map<String, dynamic>? ?? {};
    final unread = (unreadMap[myId] as num?)?.toInt() ?? 0;

    return ConversationModel(
      id: j['_id'] as String,
      participants: participants,
      lastMessageText: j['lastMessageText'] as String?,
      lastMessageTime: j['lastMessageTime'] != null
          ? DateTime.parse(j['lastMessageTime'] as String)
          : null,
      unreadCount: unread,
      isGroup: (j['type'] as String?) == 'group',
    );
  }

  /// Returns the other participant (not current user)
  UserModel otherUser(String myId) => participants.firstWhere(
        (u) => u.id != myId,
    orElse: () => participants.first,
  );

  ConversationModel copyWith({
    String? lastMessageText,
    DateTime? lastMessageTime,
    int? unreadCount,
  }) =>
      ConversationModel(
        id: id,
        participants: participants,
        lastMessageText: lastMessageText ?? this.lastMessageText,
        lastMessageTime: lastMessageTime ?? this.lastMessageTime,
        unreadCount: unreadCount ?? this.unreadCount,
        isMuted: isMuted,
        isGroup: isGroup,
      );
}