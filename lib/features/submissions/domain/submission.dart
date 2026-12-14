import 'package:flutter/material.dart';

/// Categorizes what kind of work a student uploaded so the mentor sees context immediately.
enum WorkSource {
  schoolWorksheet('school_worksheet', 'School Sheet', 'School Worksheet'),
  mentorWorksheet('mentor_worksheet', 'By Mentor', 'Mentor Worksheet'),
  studentQuestion('student_question', 'My Question', 'Student Question');

  const WorkSource(this.apiValue, this.studentLabel, this.mentorLabel);

  final String apiValue;
  final String studentLabel;
  final String mentorLabel;

  IconData get icon => switch (this) {
    WorkSource.schoolWorksheet => Icons.school_rounded,
    WorkSource.mentorWorksheet => Icons.assignment_ind_rounded,
    WorkSource.studentQuestion => Icons.help_outline_rounded,
  };

  static WorkSource parse(String? raw) {
    return switch (raw) {
      'mentor_worksheet' => WorkSource.mentorWorksheet,
      'student_question' => WorkSource.studentQuestion,
      _ => WorkSource.schoolWorksheet,
    };
  }
}

/// Review status of a student's worksheet submission.
enum SubmissionStatus {
  pending,
  approved,
  rejected;

  static SubmissionStatus parse(String? raw) {
    return switch (raw) {
      'approved' => SubmissionStatus.approved,
      'rejected' => SubmissionStatus.rejected,
      _ => SubmissionStatus.pending,
    };
  }
}

/// Immutable worksheet submission matching `public.submissions`.
class Submission {
  const Submission({
    required this.id,
    required this.studentId,
    required this.storagePath,
    required this.status,
    required this.bonusXp,
    required this.createdAt,
    this.subjectId,
    this.subjectName,
    this.blockId,
    this.note,
    this.workSource = WorkSource.schoolWorksheet,
    this.feedback,
    this.reviewedAt,
  });

  final String id;
  final String studentId;
  final String storagePath;
  final SubmissionStatus status;
  final int bonusXp;
  final DateTime createdAt;
  final String? subjectId;
  final String? subjectName;
  final String? blockId;
  final String? note;
  final WorkSource workSource;
  final String? feedback;
  final DateTime? reviewedAt;

  factory Submission.fromJson(Map<String, dynamic> json) {
    final subjectObj = json['subjects'];
    final nestedName = subjectObj is Map<String, dynamic>
        ? subjectObj['name'] as String?
        : null;

    return Submission(
      id: json['id'] as String,
      studentId: json['student_id'] as String,
      storagePath: json['storage_path'] as String,
      status: SubmissionStatus.parse(json['status'] as String?),
      bonusXp: (json['bonus_xp'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.parse(json['created_at'] as String),
      subjectId: json['subject_id'] as String?,
      subjectName: (json['subject_name'] as String?) ?? nestedName,
      blockId: json['block_id'] as String?,
      note: json['note'] as String?,
      workSource: WorkSource.parse(json['work_source'] as String?),
      feedback: json['feedback'] as String?,
      reviewedAt: json['reviewed_at'] != null
          ? DateTime.parse(json['reviewed_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'student_id': studentId,
    'storage_path': storagePath,
    'status': status.name,
    'bonus_xp': bonusXp,
    'created_at': createdAt.toIso8601String(),
    'subject_id': subjectId,
    'subject_name': subjectName,
    'block_id': blockId,
    'note': note,
    'work_source': workSource.apiValue,
    'feedback': feedback,
    'reviewed_at': reviewedAt?.toIso8601String(),
  };
}
