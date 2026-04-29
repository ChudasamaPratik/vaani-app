class UserModel {
  final String id;
  final String username;
  final String email;
  final String? phone;
  final String? displayName;
  final String? profilePhoto;
  final String? bio;
  final bool isOnline;
  final DateTime? lastSeen;
  final bool isVerified;

  const UserModel({
    required this.id,
    required this.username,
    required this.email,
    this.phone,
    this.displayName,
    this.profilePhoto,
    this.bio,
    this.isOnline = false,
    this.lastSeen,
    this.isVerified = false,
  });

  factory UserModel.fromJson(Map<String, dynamic> j) => UserModel(
    id: j['_id'] as String,
    username: j['username'] as String,
    email: j['email'] as String? ?? '',
    phone: j['phone'] as String?,
    // Empty string should become null
    displayName: (j['displayName'] as String?)?.isEmpty == true
        ? null
        : j['displayName'] as String?,
    profilePhoto: j['profilePhoto'] as String?,
    bio: j['bio'] as String?,
    isOnline: j['isOnline'] as bool? ?? false,
    lastSeen: j['lastSeen'] != null
        ? DateTime.parse(j['lastSeen'] as String)
        : null,
    isVerified: j['isVerified'] as bool? ?? false,
  );

  UserModel copyWith({
    String? displayName,
    String? profilePhoto,
    String? bio,
    bool? isOnline,
    DateTime? lastSeen,
  }) =>
      UserModel(
        id: id,
        username: username,
        email: email,
        phone: phone,
        displayName: displayName ?? this.displayName,
        profilePhoto: profilePhoto ?? this.profilePhoto,
        bio: bio ?? this.bio,
        isOnline: isOnline ?? this.isOnline,
        lastSeen: lastSeen ?? this.lastSeen,
        isVerified: isVerified,
      );
}