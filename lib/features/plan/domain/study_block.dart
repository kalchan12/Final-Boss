import 'package:final_boss/core/utils/date_helpers.dart';

/// Immutable study block matching `public.study_blocks`.
class StudyBlock {
  const StudyBlock({
    required this.id,
    required this.studentId,
    required this.subjectId,
    required this.title,
    required this.plannedDate,
    required this.startTime,
    required this.durationMin,
    this.seriesId,
    required this.createdBy,
  });

  final String id;
  final String studentId;
  final String? subjectId;
  final String title;
  final String plannedDate; // YYYY-MM-DD
  final String startTime; // HH:MM:SS
  final int durationMin;
  final String? seriesId;
  final String createdBy;

  DateTime get plannedDateValue => DateHelpers.parseIsoDate(plannedDate);

  String get shortStartTime => DateHelpers.shortTimeLabel(startTime);

  factory StudyBlock.fromJson(Map<String, dynamic> json) {
    return StudyBlock(
      id: json['id'] as String,
      studentId: json['student_id'] as String,
      subjectId: json['subject_id'] as String?,
      title: json['title'] as String,
      plannedDate: json['planned_date'] as String,
      startTime: json['start_time'] as String,
      durationMin: (json['duration_min'] as num).toInt(),
      seriesId: json['series_id'] as String?,
      createdBy: json['created_by'] as String,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'student_id': studentId,
    'subject_id': subjectId,
    'title': title,
    'planned_date': plannedDate,
    'start_time': startTime,
    'duration_min': durationMin,
    'series_id': seriesId,
    'created_by': createdBy,
  };
}

/// Input used when creating or editing a study block.
class StudyBlockDraft {
  const StudyBlockDraft({
    this.subjectId,
    required this.title,
    required this.plannedDate,
    required this.startTime,
    required this.durationMin,
    this.repeatWeekly = false,
  });

  final String? subjectId;
  final String title;
  final DateTime plannedDate;
  final String startTime; // HH:MM:SS
  final int durationMin;
  final bool repeatWeekly;
}
