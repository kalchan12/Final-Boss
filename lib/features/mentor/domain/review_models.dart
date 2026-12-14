import 'package:final_boss/features/submissions/domain/submission.dart';

/// Pending worksheet submission item displayed in the mentor's review queue.
class PendingReviewItem {
  const PendingReviewItem({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.studentNickname,
    required this.storagePath,
    required this.createdAt,
    this.signedImageUrl,
    this.subjectName,
    this.note,
    this.workSource = WorkSource.schoolWorksheet,
  });

  final String id;
  final String studentId;
  final String studentName;
  final String studentNickname;
  final String storagePath;
  final DateTime createdAt;
  final String? signedImageUrl;
  final String? subjectName;
  final String? note;
  final WorkSource workSource;

  PendingReviewItem copyWith({String? signedImageUrl}) {
    return PendingReviewItem(
      id: id,
      studentId: studentId,
      studentName: studentName,
      studentNickname: studentNickname,
      storagePath: storagePath,
      createdAt: createdAt,
      signedImageUrl: signedImageUrl ?? this.signedImageUrl,
      subjectName: subjectName,
      note: note,
      workSource: workSource,
    );
  }
}

/// Result returned by `review_submission` RPC.
class ReviewOutcome {
  const ReviewOutcome({
    required this.id,
    required this.status,
    required this.xpAwarded,
  });

  final String id;
  final String status;
  final int xpAwarded;

  factory ReviewOutcome.fromJson(Map<String, dynamic> json) {
    return ReviewOutcome(
      id: json['id'] as String,
      status: json['status'] as String,
      xpAwarded: (json['xp_awarded'] as num?)?.toInt() ?? 0,
    );
  }
}
