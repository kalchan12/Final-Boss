import 'package:final_boss/features/mentor/domain/mock_test_models.dart';
import 'package:final_boss/features/mentor/domain/student_detail_models.dart';
import 'package:final_boss/features/profile/domain/quest_score.dart';

/// Read-only student progress snapshot returned by `get_parent_overview`.
class ParentOverview {
  const ParentOverview({
    this.isLinked = true,
    required this.studentId,
    required this.studentDisplayName,
    required this.studentNickname,
    required this.avatarKey,
    this.avatarPath,
    this.mentorDisplayName,
    this.mentorNickname,
    required this.totalXp,
    required this.level,
    required this.levelStartXp,
    required this.nextLevelXp,
    required this.streak,
    required this.longestStreak,
    required this.freezes,
    this.daysUntilExam,
    this.isFinalSprint = false,
    required this.todayPlannedBlocks,
    required this.todayDoneBlocks,
    required this.weeklySubmissionTarget,
    required this.weeklyApprovedSubmissions,
    required this.questScore,
    required this.adherenceLast14,
    required this.recentMockTests,
  });

  const ParentOverview.unlinked()
    : isLinked = false,
      studentId = '',
      studentDisplayName = '',
      studentNickname = '',
      avatarKey = 'default',
      avatarPath = null,
      mentorDisplayName = null,
      mentorNickname = null,
      totalXp = 0,
      level = 1,
      levelStartXp = 0,
      nextLevelXp = 50,
      streak = 0,
      longestStreak = 0,
      freezes = 0,
      daysUntilExam = null,
      isFinalSprint = false,
      todayPlannedBlocks = 0,
      todayDoneBlocks = 0,
      weeklySubmissionTarget = 3,
      weeklyApprovedSubmissions = 0,
      questScore = const QuestScore(
        total: 0,
        effort: 0,
        readiness: 0,
        consistencyPts: 0,
        streakPts: 0,
        workPts: 0,
        readinessPct: 0,
        isLocked: false,
        tip: '',
      ),
      adherenceLast14 = const [],
      recentMockTests = const [];

  final bool isLinked;
  final String studentId;
  final String studentDisplayName;
  final String studentNickname;
  final String avatarKey;
  final String? avatarPath;
  final String? mentorDisplayName;
  final String? mentorNickname;
  final int totalXp;
  final int level;
  final int levelStartXp;
  final int nextLevelXp;
  final int streak;
  final int longestStreak;
  final int freezes;
  final int? daysUntilExam;
  final bool isFinalSprint;
  final int todayPlannedBlocks;
  final int todayDoneBlocks;
  final int weeklySubmissionTarget;
  final int weeklyApprovedSubmissions;
  final QuestScore questScore;
  final List<AdherenceDay> adherenceLast14;
  final List<MockTest> recentMockTests;

  factory ParentOverview.fromJson(Map<String, dynamic> json) {
    final linked = (json['linked'] as bool?) ?? true;
    if (!linked || json['student_id'] == null) {
      return const ParentOverview.unlinked();
    }

    final adherenceRaw = json['adherence_last_14'];
    final adherence = adherenceRaw is List
        ? adherenceRaw
              .whereType<Map<String, dynamic>>()
              .map(AdherenceDay.fromJson)
              .toList(growable: false)
        : const <AdherenceDay>[];

    final mocksRaw = json['recent_mock_tests'];
    final mocks = mocksRaw is List
        ? mocksRaw
              .whereType<Map<String, dynamic>>()
              .map(MockTest.fromJson)
              .toList(growable: false)
        : const <MockTest>[];

    final qsRaw = json['quest_score'];
    final questScore = qsRaw is Map<String, dynamic>
        ? QuestScore.fromJson(qsRaw)
        : const QuestScore(
            total: 0,
            effort: 0,
            readiness: 0,
            consistencyPts: 0,
            streakPts: 0,
            workPts: 0,
            readinessPct: 0,
            isLocked: false,
            tip: '',
          );

    return ParentOverview(
      isLinked: true,
      studentId: json['student_id'] as String,
      studentDisplayName:
          (json['student_display_name'] as String?) ?? 'Student',
      studentNickname: (json['student_nickname'] as String?) ?? 'student',
      avatarKey: (json['avatar_key'] as String?) ?? 'default',
      avatarPath: json['avatar_path'] as String?,
      mentorDisplayName: json['mentor_display_name'] as String?,
      mentorNickname: json['mentor_nickname'] as String?,
      totalXp: (json['total_xp'] as num?)?.toInt() ?? 0,
      level: (json['level'] as num?)?.toInt() ?? 1,
      levelStartXp: (json['level_start_xp'] as num?)?.toInt() ?? 0,
      nextLevelXp: (json['next_level_xp'] as num?)?.toInt() ?? 50,
      streak: (json['streak'] as num?)?.toInt() ?? 0,
      longestStreak: (json['longest_streak'] as num?)?.toInt() ?? 0,
      freezes: (json['freezes'] as num?)?.toInt() ?? 0,
      daysUntilExam: (json['days_until_exam'] as num?)?.toInt(),
      isFinalSprint: (json['is_final_sprint'] as bool?) ?? false,
      todayPlannedBlocks:
          (json['today_planned_blocks'] as num?)?.toInt() ?? 0,
      todayDoneBlocks: (json['today_done_blocks'] as num?)?.toInt() ?? 0,
      weeklySubmissionTarget:
          (json['weekly_submission_target'] as num?)?.toInt() ?? 3,
      weeklyApprovedSubmissions:
          (json['weekly_approved_submissions'] as num?)?.toInt() ?? 0,
      questScore: questScore,
      adherenceLast14: adherence,
      recentMockTests: mocks,
    );
  }
}
