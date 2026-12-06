enum AuthProvider { google, apple, local }

class UserProfile {
  static const displayNameMaxLength = 40;

  const UserProfile({
    required this.id,
    required this.authProvider,
    required this.createdAt,
    required this.updatedAt,
    this.displayName,
    this.email,
    this.photoUrl,
    this.profileIconKey = 'builder',
    this.streakSaves = 3,
  });

  final String id;
  final String? displayName;
  final String? email;
  final String? photoUrl;
  final String profileIconKey;
  final int streakSaves;
  final AuthProvider authProvider;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserProfile copyWith({
    String? id,
    String? displayName,
    String? email,
    String? photoUrl,
    String? profileIconKey,
    int? streakSaves,
    AuthProvider? authProvider,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool clearEmail = false,
    bool clearPhotoUrl = false,
  }) {
    return UserProfile(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      email: clearEmail ? null : email ?? this.email,
      photoUrl: clearPhotoUrl ? null : photoUrl ?? this.photoUrl,
      profileIconKey: profileIconKey ?? this.profileIconKey,
      streakSaves: streakSaves ?? this.streakSaves,
      authProvider: authProvider ?? this.authProvider,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'displayName': displayName,
      'email': email,
      'photoUrl': photoUrl,
      'profileIconKey': profileIconKey,
      'streakSaves': streakSaves,
      'authProvider': authProvider.name,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory UserProfile.fromJson(Map<String, Object?> json) {
    return UserProfile(
      id: json['id'] as String,
      displayName: json['displayName'] as String?,
      email: json['email'] as String?,
      photoUrl: json['photoUrl'] as String?,
      profileIconKey: json['profileIconKey'] as String? ?? 'builder',
      streakSaves: ((json['streakSaves'] as num?)?.toInt() ?? 3)
          .clamp(0, 9999)
          .toInt(),
      authProvider: AuthProvider.values.firstWhere(
        (provider) => provider.name == json['authProvider'],
        orElse: () => AuthProvider.local,
      ),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }
}
