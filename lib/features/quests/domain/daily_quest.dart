/// Immutable daily quest model matching `daily_quests` returned in Home HUD.
class DailyQuest {
  const DailyQuest({
    required this.id,
    required this.kind,
    required this.target,
    required this.progress,
    required this.xp,
    required this.completed,
    this.planTomorrowMode = false,
  });

  final String id;
  final String kind; // 'first_block', 'submit_one', 'finish_all_blocks'
  final int target;
  final int progress;
  final int xp;
  final bool completed;
  final bool planTomorrowMode;

  factory DailyQuest.fromJson(Map<String, dynamic> json) {
    return DailyQuest(
      id: json['id'] as String,
      kind: json['kind'] as String,
      target: (json['target'] as num?)?.toInt() ?? 1,
      progress: (json['progress'] as num?)?.toInt() ?? 0,
      xp: (json['xp'] as num?)?.toInt() ?? 10,
      completed: (json['completed'] as bool?) ?? false,
      planTomorrowMode: (json['plan_tomorrow_mode'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind,
    'target': target,
    'progress': progress,
    'xp': xp,
    'completed': completed,
    'plan_tomorrow_mode': planTomorrowMode,
  };
}

/// Result returned by `open_daily_chest()` RPC.
class ChestReward {
  const ChestReward({
    required this.xpGained,
    required this.totalXp,
    required this.level,
    required this.levelUp,
  });

  final int xpGained;
  final int totalXp;
  final int level;
  final bool levelUp;

  factory ChestReward.fromJson(Map<String, dynamic> json) {
    return ChestReward(
      xpGained: (json['xp_gained'] as num?)?.toInt() ?? 0,
      totalXp: (json['total_xp'] as num?)?.toInt() ?? 0,
      level: (json['level'] as num?)?.toInt() ?? 1,
      levelUp: (json['level_up'] as bool?) ?? false,
    );
  }
}
