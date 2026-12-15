/// Immutable per-student summary returned by `get_mentor_overview()`.
class MentorStudentOverview {
  const MentorStudentOverview({
    required this.studentId,
    required this.displayName,
    required this.nickname,
    required this.avatarKey,
    this.avatarPath,
    required this.questScore,
    required this.streak,
    required this.freezes,
    required this.xpThisWeek,
    required this.totalXp,
    required this.level,
    required this.pendingReviews,
    this.lastActiveDate,
  });

  final String studentId;
  final String displayName;
  final String nickname;
  final String avatarKey;
  final String? avatarPath;
  final int questScore;
  final int streak;
  final int freezes;
  final int xpThisWeek;
  final int totalXp;
  final int level;
  final int pendingReviews;
  final String? lastActiveDate;

  factory MentorStudentOverview.fromJson(Map<String, dynamic> json) {
    return MentorStudentOverview(
      studentId: json['student_id'] as String,
      displayName: json['display_name'] as String,
      nickname: json['nickname'] as String,
      avatarKey: (json['avatar_key'] as String?) ?? 'default',
      avatarPath: json['avatar_path'] as String?,
      questScore: (json['quest_score'] as num?)?.toInt() ?? 0,
      streak: (json['streak'] as num?)?.toInt() ?? 0,
      freezes: (json['freezes'] as num?)?.toInt() ?? 0,
      xpThisWeek: (json['xp_this_week'] as num?)?.toInt() ?? 0,
      totalXp: (json['total_xp'] as num?)?.toInt() ?? 0,
      level: (json['level'] as num?)?.toInt() ?? 1,
      pendingReviews: (json['pending_reviews'] as num?)?.toInt() ?? 0,
      lastActiveDate: json['last_active_date'] as String?,
    );
  }
}
