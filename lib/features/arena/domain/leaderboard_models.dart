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
    this.avatarPath,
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
  final String? avatarPath;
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
      avatarPath: json['avatar_path'] as String?,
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

/// Weekly prize info shown on Home and the Arena leaderboard.
class WeeklyPrize {
  const WeeklyPrize({
    required this.title,
    this.rewardAmountEtb = 0,
    this.weekStart,
    this.weekEnd,
    this.winnerNickname,
    this.awardedAt,
  });

  final String title;
  final int rewardAmountEtb;
  final String? weekStart;
  final String? weekEnd;
  final String? winnerNickname;
  final String? awardedAt;

  bool get hasMoney => rewardAmountEtb > 0;
  String get formattedMoney => '$rewardAmountEtb Birr';

  factory WeeklyPrize.fromJson(Map<String, dynamic> json) {
    return WeeklyPrize(
      title: (json['title'] as String?) ?? 'Weekly Prize',
      rewardAmountEtb: (json['reward_amount_etb'] as num?)?.toInt() ?? 0,
      weekStart: json['week_start'] as String?,
      weekEnd: json['week_end'] as String?,
      winnerNickname: json['winner_nickname'] as String?,
      awardedAt: json['awarded_at'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'title': title,
    'reward_amount_etb': rewardAmountEtb,
    'week_start': weekStart,
    'week_end': weekEnd,
    'winner_nickname': winnerNickname,
    'awarded_at': awardedAt,
  };
}

/// Leaderboard payload returned by `get_leaderboard(period)`.
class LeaderboardData {
  const LeaderboardData({
    required this.period,
    required this.entries,
    this.weekEnd,
    this.prize,
  });

  final LeaderboardPeriod period;
  final List<LeaderboardEntry> entries;
  final String? weekEnd;
  final WeeklyPrize? prize;

  factory LeaderboardData.fromJson(Map<String, dynamic> json) {
    final rawEntries = (json['entries'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();
    final rawPrize = json['prize'];

    return LeaderboardData(
      period: json['period'] == 'all'
          ? LeaderboardPeriod.all
          : LeaderboardPeriod.week,
      weekEnd: json['week_end'] as String?,
      prize: rawPrize is Map<String, dynamic>
          ? WeeklyPrize.fromJson(rawPrize)
          : null,
      entries: rawEntries.map(LeaderboardEntry.fromJson).toList(),
    );
  }
}
