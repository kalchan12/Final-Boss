import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/core/utils/date_helpers.dart';
import 'package:final_boss/features/arena/domain/leaderboard_models.dart';
import 'package:final_boss/features/quests/domain/daily_quest.dart';
import 'package:final_boss/features/subjects/domain/subject.dart';
import 'package:flutter/material.dart';

/// Immutable study block shown on today's Home HUD.
class TodayStudyBlock {
  const TodayStudyBlock({
    required this.id,
    required this.title,
    required this.plannedDate,
    required this.startTime,
    required this.durationMin,
    this.subjectId,
    this.subjectName,
    this.subjectColorHex,
    this.subjectIconKey,
    this.checkInStatus = 'pending',
    this.xpAwarded = 0,
    this.actualMinutes = 0,
  });

  final String id;
  final String title;
  final String plannedDate;
  final String startTime;
  final int durationMin;
  final String? subjectId;
  final String? subjectName;
  final String? subjectColorHex;
  final String? subjectIconKey;
  final String checkInStatus; // 'pending', 'started', 'done'
  final int xpAwarded;
  final int actualMinutes;

  bool get isDone => checkInStatus == 'done';
  bool get isStarted => checkInStatus == 'started';
  String get shortTime => DateHelpers.shortTimeLabel(startTime);

  Color get accentColor => subjectColorHex == null
      ? AppColors.primary
      : AppColors.fromSubjectHex(subjectColorHex!);

  IconData get iconData => Subject.iconForKey(subjectIconKey ?? 'book');

  factory TodayStudyBlock.fromJson(Map<String, dynamic> json) {
    return TodayStudyBlock(
      id: json['id'] as String,
      title: json['title'] as String,
      plannedDate: json['planned_date'] as String,
      startTime: json['start_time'] as String,
      durationMin: (json['duration_min'] as num).toInt(),
      subjectId: json['subject_id'] as String?,
      subjectName: json['subject_name'] as String?,
      subjectColorHex: json['subject_color'] as String?,
      subjectIconKey: json['subject_icon'] as String?,
      checkInStatus: (json['check_in_status'] as String?) ?? 'pending',
      xpAwarded: (json['xp_awarded'] as num?)?.toInt() ?? 0,
      actualMinutes: (json['actual_minutes'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'planned_date': plannedDate,
    'start_time': startTime,
    'duration_min': durationMin,
    'subject_id': subjectId,
    'subject_name': subjectName,
    'subject_color': subjectColorHex,
    'subject_icon': subjectIconKey,
    'check_in_status': checkInStatus,
    'xp_awarded': xpAwarded,
    'actual_minutes': actualMinutes,
  };
}

/// Optional streak-break conversion info returned by `sync_streak`.
class StreakSyncNotice {
  const StreakSyncNotice({
    required this.streakLost,
    required this.oldStreak,
    required this.conversionXp,
    required this.freezesUsed,
  });

  final bool streakLost;
  final int oldStreak;
  final int conversionXp;
  final int freezesUsed;

  factory StreakSyncNotice.fromJson(Map<String, dynamic> json) {
    return StreakSyncNotice(
      streakLost: (json['streak_lost'] as bool?) ?? false,
      oldStreak: (json['old_streak'] as num?)?.toInt() ?? 0,
      conversionXp: (json['conversion_xp'] as num?)?.toInt() ?? 0,
      freezesUsed: (json['freezes_used'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'streak_lost': streakLost,
    'old_streak': oldStreak,
    'conversion_xp': conversionXp,
    'freezes_used': freezesUsed,
  };
}

/// Immutable Home HUD payload from `get_home_summary()` (also cached locally).
class HomeSummary {
  const HomeSummary({
    required this.nickname,
    required this.avatarKey,
    this.avatarPath,
    required this.totalXp,
    required this.level,
    required this.levelStartXp,
    required this.nextLevelXp,
    required this.streak,
    required this.longestStreak,
    required this.freezes,
    this.daysUntilExam,
    this.isFinalSprint = false,
    this.dailyTargetBlocks = 3,
    this.todayDoneBlocks = 0,
    this.doubleXpActive = false,
    this.streakSync,
    required this.todayBlocks,
    this.dailyQuests = const [],
    this.chestReady = false,
    this.chestOpened = false,
    this.weeklySubmissionTarget = 3,
    this.weeklyApprovedSubmissions = 0,
    this.weeklyPrize,
  });

  final String nickname;
  final String avatarKey;
  final String? avatarPath;
  final int totalXp;
  final int level;
  final int levelStartXp;
  final int nextLevelXp;
  final int streak;
  final int longestStreak;
  final int freezes;
  final int? daysUntilExam;
  final bool isFinalSprint;
  final int dailyTargetBlocks;
  final int todayDoneBlocks;
  final bool doubleXpActive;
  final StreakSyncNotice? streakSync;
  final List<TodayStudyBlock> todayBlocks;
  final List<DailyQuest> dailyQuests;
  final bool chestReady;
  final bool chestOpened;
  final int weeklySubmissionTarget;
  final int weeklyApprovedSubmissions;
  final WeeklyPrize? weeklyPrize;

  bool get sprintActive =>
      isFinalSprint || (daysUntilExam != null && daysUntilExam! <= 14);

  factory HomeSummary.fromJson(Map<String, dynamic> json) {
    final rawBlocks = (json['today_blocks'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();
    final rawQuests = (json['daily_quests'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();
    final rawSync = json['streak_sync'];
    final rawPrize = json['weekly_prize'];

    return HomeSummary(
      nickname: (json['nickname'] as String?) ?? 'Player',
      avatarKey: (json['avatar_key'] as String?) ?? 'default',
      avatarPath: json['avatar_path'] as String?,
      totalXp: (json['total_xp'] as num?)?.toInt() ?? 0,
      level: (json['level'] as num?)?.toInt() ?? 1,
      levelStartXp: (json['level_start_xp'] as num?)?.toInt() ?? 0,
      nextLevelXp: (json['next_level_xp'] as num?)?.toInt() ?? 50,
      streak: (json['streak'] as num?)?.toInt() ?? 0,
      longestStreak: (json['longest_streak'] as num?)?.toInt() ?? 0,
      freezes: (json['freezes'] as num?)?.toInt() ?? 0,
      daysUntilExam: (json['days_until_exam'] as num?)?.toInt(),
      isFinalSprint: (json['is_final_sprint'] as bool?) ?? false,
      dailyTargetBlocks: (json['daily_target_blocks'] as num?)?.toInt() ?? 3,
      todayDoneBlocks: (json['today_done_blocks'] as num?)?.toInt() ?? 0,
      doubleXpActive: (json['double_xp_active'] as bool?) ?? false,
      streakSync: rawSync is Map<String, dynamic>
          ? StreakSyncNotice.fromJson(rawSync)
          : null,
      todayBlocks: rawBlocks.map(TodayStudyBlock.fromJson).toList(),
      dailyQuests: rawQuests.map(DailyQuest.fromJson).toList(),
      chestReady: (json['chest_ready'] as bool?) ?? false,
      chestOpened: (json['chest_opened'] as bool?) ?? false,
      weeklySubmissionTarget:
          (json['weekly_submission_target'] as num?)?.toInt() ?? 3,
      weeklyApprovedSubmissions:
          (json['weekly_approved_submissions'] as num?)?.toInt() ?? 0,
      weeklyPrize: rawPrize is Map<String, dynamic>
          ? WeeklyPrize.fromJson(rawPrize)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'nickname': nickname,
    'avatar_key': avatarKey,
    'avatar_path': avatarPath,
    'total_xp': totalXp,
    'level': level,
    'level_start_xp': levelStartXp,
    'next_level_xp': nextLevelXp,
    'streak': streak,
    'longest_streak': longestStreak,
    'freezes': freezes,
    'days_until_exam': daysUntilExam,
    'is_final_sprint': isFinalSprint,
    'daily_target_blocks': dailyTargetBlocks,
    'today_done_blocks': todayDoneBlocks,
    'double_xp_active': doubleXpActive,
    'streak_sync': streakSync?.toJson(),
    'today_blocks': [for (final b in todayBlocks) b.toJson()],
    'daily_quests': [for (final q in dailyQuests) q.toJson()],
    'chest_ready': chestReady,
    'chest_opened': chestOpened,
    'weekly_submission_target': weeklySubmissionTarget,
    'weekly_approved_submissions': weeklyApprovedSubmissions,
    'weekly_prize': weeklyPrize?.toJson(),
  };
}
