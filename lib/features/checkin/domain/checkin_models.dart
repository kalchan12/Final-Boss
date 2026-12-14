/// Active check-in session returned by `start_check_in` RPC.
class CheckInSession {
  const CheckInSession({
    required this.id,
    required this.blockId,
    required this.startedAt,
    required this.serverNow,
    required this.durationMin,
    required this.status,
  });

  final String id;
  final String blockId;
  final DateTime startedAt;
  final DateTime serverNow;
  final int durationMin;
  final String status;

  factory CheckInSession.fromJson(Map<String, dynamic> json) {
    return CheckInSession(
      id: json['id'] as String,
      blockId: json['block_id'] as String,
      startedAt: DateTime.parse(json['started_at'] as String).toUtc(),
      serverNow: json['server_now'] != null
          ? DateTime.parse(json['server_now'] as String).toUtc()
          : DateTime.now().toUtc(),
      durationMin: (json['duration_min'] as num).toInt(),
      status: json['status'] as String,
    );
  }
}

/// Summary returned by `complete_check_in` RPC.
class CheckInCompletionSummary {
  const CheckInCompletionSummary({
    required this.xpGained,
    required this.blockXp,
    required this.streakXp,
    required this.totalXp,
    required this.level,
    required this.levelUp,
    required this.streak,
    required this.freezes,
    required this.freezeEarned,
    this.actualMinutes = 0,
    this.actualSeconds = 0,
  });

  final int xpGained;
  final int blockXp;
  final int streakXp;
  final int totalXp;
  final int level;
  final bool levelUp;
  final int streak;
  final int freezes;
  final bool freezeEarned;
  final int actualMinutes;
  final int actualSeconds;

  factory CheckInCompletionSummary.fromJson(Map<String, dynamic> json) {
    return CheckInCompletionSummary(
      xpGained: (json['xp_gained'] as num).toInt(),
      blockXp: (json['block_xp'] as num).toInt(),
      streakXp: (json['streak_xp'] as num).toInt(),
      totalXp: (json['total_xp'] as num).toInt(),
      level: (json['level'] as num).toInt(),
      levelUp: (json['level_up'] as bool?) ?? false,
      streak: (json['streak'] as num).toInt(),
      freezes: (json['freezes'] as num).toInt(),
      freezeEarned: (json['freeze_earned'] as bool?) ?? false,
      actualMinutes: (json['actual_minutes'] as num?)?.toInt() ?? 0,
      actualSeconds: (json['actual_seconds'] as num?)?.toInt() ?? 0,
    );
  }
}
