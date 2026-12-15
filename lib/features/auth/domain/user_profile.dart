/// User roles enforced by Postgres (`profiles.role`).
enum AppRole {
  student,
  mentor,
  parent;

  static AppRole? tryParse(String? raw) {
    return switch (raw) {
      'student' => AppRole.student,
      'mentor' => AppRole.mentor,
      'parent' => AppRole.parent,
      _ => null,
    };
  }
}

/// Immutable profile model matching `public.profiles`.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.role,
    required this.displayName,
    required this.nickname,
    required this.avatarKey,
    this.avatarPath,
    required this.mentorId,
    this.linkedStudentId,
    required this.timezone,
  });

  final String id;
  final AppRole role;
  final String displayName;
  final String nickname;
  final String avatarKey;
  final String? avatarPath;
  final String? mentorId;
  final String? linkedStudentId;
  final String timezone;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final role = AppRole.tryParse(json['role'] as String?);
    if (role == null) {
      throw const FormatException('Invalid or missing profile role.');
    }

    return UserProfile(
      id: json['id'] as String,
      role: role,
      displayName: json['display_name'] as String,
      nickname: json['nickname'] as String,
      avatarKey: (json['avatar_key'] as String?) ?? 'default',
      avatarPath: json['avatar_path'] as String?,
      mentorId: json['mentor_id'] as String?,
      linkedStudentId: json['linked_student_id'] as String?,
      timezone: (json['timezone'] as String?) ?? 'Africa/Addis_Ababa',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'role': role.name,
    'display_name': displayName,
    'nickname': nickname,
    'avatar_key': avatarKey,
    'avatar_path': avatarPath,
    'mentor_id': mentorId,
    'linked_student_id': linkedStudentId,
    'timezone': timezone,
  };
}

/// Mentor summary shown during student self-registration.
class MentorOption {
  const MentorOption({
    required this.id,
    required this.displayName,
    required this.nickname,
  });

  final String id;
  final String displayName;
  final String nickname;

  factory MentorOption.fromJson(Map<String, dynamic> json) {
    return MentorOption(
      id: json['id'] as String,
      displayName: (json['display_name'] as String?) ?? 'Mentor',
      nickname: (json['nickname'] as String?) ?? 'mentor',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'display_name': displayName,
    'nickname': nickname,
  };
}
