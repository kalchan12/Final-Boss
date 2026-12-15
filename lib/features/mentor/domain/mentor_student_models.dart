/// Immutable summary of a student shown in the mentor's Students tab.
class StudentSummary {
  const StudentSummary({
    required this.id,
    required this.displayName,
    required this.nickname,
    required this.avatarKey,
    this.avatarPath,
    required this.timezone,
  });

  final String id;
  final String displayName;
  final String nickname;
  final String avatarKey;
  final String? avatarPath;
  final String timezone;

  factory StudentSummary.fromJson(Map<String, dynamic> json) {
    return StudentSummary(
      id: json['id'] as String,
      displayName: json['display_name'] as String,
      nickname: json['nickname'] as String,
      avatarKey: (json['avatar_key'] as String?) ?? 'default',
      avatarPath: json['avatar_path'] as String?,
      timezone: (json['timezone'] as String?) ?? 'Africa/Addis_Ababa',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'display_name': displayName,
    'nickname': nickname,
    'avatar_key': avatarKey,
    'avatar_path': avatarPath,
    'timezone': timezone,
  };
}

/// Payload sent by the mentor to the `create-student` Edge Function.
class CreateStudentInput {
  const CreateStudentInput({
    required this.email,
    required this.password,
    required this.displayName,
    required this.nickname,
    this.grade = 11,
    this.timezone = 'Africa/Addis_Ababa',
    this.examDate,
  });

  final String email;
  final String password;
  final String displayName;
  final String nickname;
  final int grade;
  final String timezone;
  final String? examDate;

  Map<String, dynamic> toJson() => {
    'email': email.trim(),
    'password': password,
    'display_name': displayName.trim(),
    'nickname': nickname.trim(),
    'grade': grade,
    'timezone': timezone,
    if (examDate != null) 'exam_date': examDate,
  };
}
