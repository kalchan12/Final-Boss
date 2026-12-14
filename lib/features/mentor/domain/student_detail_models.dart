import 'package:final_boss/core/utils/date_helpers.dart';

/// One day inside the 14-day adherence heatmap.
class AdherenceDay {
  const AdherenceDay({
    required this.date,
    required this.planned,
    required this.done,
  });

  final String date;
  final int planned;
  final int done;

  factory AdherenceDay.fromJson(Map<String, dynamic> json) {
    return AdherenceDay(
      date: json['date'] as String,
      planned: (json['planned'] as num?)?.toInt() ?? 0,
      done: (json['done'] as num?)?.toInt() ?? 0,
    );
  }
}

/// One XP ledger entry shown in the mentor's student detail screen.
class XpHistoryEntry {
  const XpHistoryEntry({
    required this.amount,
    required this.reason,
    required this.localDay,
  });

  final int amount;
  final String reason;
  final String localDay;

  factory XpHistoryEntry.fromJson(Map<String, dynamic> json) {
    return XpHistoryEntry(
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      reason: json['reason'] as String,
      localDay: json['local_day'] as String,
    );
  }
}

/// Upcoming planned study block summary.
class UpcomingBlock {
  const UpcomingBlock({
    required this.id,
    required this.title,
    required this.plannedDate,
    required this.startTime,
    required this.durationMin,
  });

  final String id;
  final String title;
  final String plannedDate;
  final String startTime;
  final int durationMin;

  String get shortTime => DateHelpers.shortTimeLabel(startTime);

  factory UpcomingBlock.fromJson(Map<String, dynamic> json) {
    return UpcomingBlock(
      id: json['id'] as String,
      title: json['title'] as String,
      plannedDate: json['planned_date'] as String,
      startTime: json['start_time'] as String,
      durationMin: (json['duration_min'] as num).toInt(),
    );
  }
}

/// Configurable student settings shown in mentor detail.
class StudentDetailSettings {
  const StudentDetailSettings({
    this.examDate,
    this.weeklySubmissionTarget = 3,
    this.baselineReadiness = 0,
    this.finalExamScore,
  });

  final String? examDate;
  final int weeklySubmissionTarget;
  final double baselineReadiness;
  final double? finalExamScore;

  factory StudentDetailSettings.fromJson(Map<String, dynamic> json) {
    return StudentDetailSettings(
      examDate: json['exam_date'] as String?,
      weeklySubmissionTarget:
          (json['weekly_submission_target'] as num?)?.toInt() ?? 3,
      baselineReadiness:
          (json['baseline_readiness'] as num?)?.toDouble() ?? 0,
      finalExamScore: (json['final_exam_score'] as num?)?.toDouble(),
    );
  }
}

/// Combined payload returned by `get_student_detail(student_id)`.
class StudentDetailData {
  const StudentDetailData({
    required this.adherence14d,
    required this.xpHistory,
    required this.upcomingBlocks,
    required this.settings,
  });

  final List<AdherenceDay> adherence14d;
  final List<XpHistoryEntry> xpHistory;
  final List<UpcomingBlock> upcomingBlocks;
  final StudentDetailSettings settings;

  factory StudentDetailData.fromJson(Map<String, dynamic> json) {
    final rawAdh = (json['adherence_14d'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();
    final rawXp = (json['xp_history'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();
    final rawUpcoming = (json['upcoming_blocks'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();
    final rawSettings =
        (json['settings'] as Map<String, dynamic>?) ?? const {};

    return StudentDetailData(
      adherence14d: rawAdh.map(AdherenceDay.fromJson).toList(),
      xpHistory: rawXp.map(XpHistoryEntry.fromJson).toList(),
      upcomingBlocks: rawUpcoming.map(UpcomingBlock.fromJson).toList(),
      settings: StudentDetailSettings.fromJson(rawSettings),
    );
  }
}
