/// Time window filter for the Arena leaderboard.
enum LeaderboardPeriod {
  week('week'),
  all('all');

  const LeaderboardPeriod(this.apiValue);
  final String apiValue;
}

/// Immutable leaderboard row containing nickname + avatar only (privacy rule).
class LeaderboardEntry {
  const LeaderboardEntry({
    required this.studentId,
    required this.nickname,
    required this.avatarKey,
    required this.xp,
    required this.totalXp,
    required this.level,
    required this.streak,
    required this.longestStreak,
    required this.verifiedWeek,
    required this.rank,
    required this.isMe,
  });

  final String studentId;
  final String nickname;
  final String avatarKey;
  final int xp;
  final int totalXp;
  final int level;
  final int streak;
  final int longestStreak;
  final int verifiedWeek;
  final int rank;
  final bool isMe;

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return LeaderboardEntry(
      studentId: json['student_id'] as String,
      nickname: json['nickname'] as String,
      avatarKey: (json['avatar_key'] as String?) ?? 'default',
      xp: (json['xp'] as num?)?.toInt() ?? 0,
      totalXp: (json['total_xp'] as num?)?.toInt() ?? 0,
      level: (json['level'] as num?)?.toInt() ?? 1,
      streak: (json['streak'] as num?)?.toInt() ?? 0,
      longestStreak: (json['longest_streak'] as num?)?.toInt() ?? 0,
      verifiedWeek: (json['verified_week'] as num?)?.toInt() ?? 0,
      rank: (json['rank'] as num?)?.toInt() ?? 1,
      isMe: (json['is_me'] as bool?) ?? false,
    );
  }
}

/// Leaderboard payload returned by `get_leaderboard(period)`.
class LeaderboardData {
  const LeaderboardData({
    required this.period,
    required this.entries,
    this.weekEnd,
  });

  final LeaderboardPeriod period;
  final List<LeaderboardEntry> entries;
  final String? weekEnd;

  factory LeaderboardData.fromJson(Map<String, dynamic> json) {
    final rawEntries = (json['entries'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();

    return LeaderboardData(
      period: json['period'] == 'all'
          ? LeaderboardPeriod.all
          : LeaderboardPeriod.week,
      weekEnd: json['week_end'] as String?,
      entries: rawEntries.map(LeaderboardEntry.fromJson).toList(),
    );
  }
}
