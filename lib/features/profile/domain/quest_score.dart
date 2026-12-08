/// Immutable Quest Score breakdown (0-100 = 50 Effort + 50 Readiness).
class QuestScore {
  const QuestScore({
    required this.total,
    required this.effort,
    required this.readiness,
    required this.consistencyPts,
    required this.streakPts,
    required this.workPts,
    required this.readinessPct,
    required this.isLocked,
    required this.tip,
  });

  final int total;
  final double effort;
  final double readiness;
  final double consistencyPts;
  final double streakPts;
  final double workPts;
  final double readinessPct;
  final bool isLocked;
  final String tip;

  factory QuestScore.fromJson(Map<String, dynamic> json) {
    return QuestScore(
      total: (json['total'] as num?)?.toInt() ?? 0,
      effort: (json['effort'] as num?)?.toDouble() ?? 0,
      readiness: (json['readiness'] as num?)?.toDouble() ?? 0,
      consistencyPts: (json['consistency_pts'] as num?)?.toDouble() ?? 0,
      streakPts: (json['streak_pts'] as num?)?.toDouble() ?? 0,
      workPts: (json['work_pts'] as num?)?.toDouble() ?? 0,
      readinessPct: (json['readiness_pct'] as num?)?.toDouble() ?? 0,
      isLocked: (json['is_locked'] as bool?) ?? false,
      tip: (json['tip'] as String?) ?? '',
    );
  }
}
