import 'dart:io';

import 'package:final_boss/core/demo/demo_store.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/mentor/domain/review_models.dart';
import 'package:final_boss/features/submissions/domain/submission.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Contract for loading pending student submissions and submitting mentor reviews.
abstract class MentorReviewRepository {
  Future<Result<List<PendingReviewItem>>> fetchPendingQueue();

  Future<Result<ReviewOutcome>> reviewSubmission({
    required String submissionId,
    required bool approve,
    int bonusXp = 0,
    String? feedback,
  });
}

/// Supabase-backed mentor review queue using 60-second signed URLs.
class SupabaseMentorReviewRepository implements MentorReviewRepository {
  SupabaseMentorReviewRepository(this._client);

  final SupabaseClient _client;
  static const int signedUrlExpirySeconds = 60;

  @override
  Future<Result<List<PendingReviewItem>>> fetchPendingQueue() async {
    try {
      final rows = await _client
          .from('submissions')
          .select(
            'id, student_id, storage_path, note, work_source, created_at, '
            'profiles!submissions_student_id_fkey(display_name, nickname), '
            'subjects(name)',
          )
          .eq('status', 'pending')
          .order('created_at', ascending: true);

      final items = <PendingReviewItem>[];
      for (final row in rows) {
        final profileObj = row['profiles'] as Map<String, dynamic>?;
        final subjectObj = row['subjects'] as Map<String, dynamic>?;
        final path = row['storage_path'] as String;

        String? signedUrl;
        try {
          signedUrl = await _client.storage
              .from('submissions')
              .createSignedUrl(path, signedUrlExpirySeconds);
        } catch (_) {
          signedUrl = null;
        }

        items.add(
          PendingReviewItem(
            id: row['id'] as String,
            studentId: row['student_id'] as String,
            studentName: (profileObj?['display_name'] as String?) ?? 'Student',
            studentNickname: (profileObj?['nickname'] as String?) ?? 'player',
            storagePath: path,
            createdAt: DateTime.parse(row['created_at'] as String),
            signedImageUrl: signedUrl,
            subjectName: subjectObj?['name'] as String?,
            note: row['note'] as String?,
            workSource: WorkSource.parse(row['work_source'] as String?),
          ),
        );
      }

      return Success(items);
    } catch (error) {
      if (error is SocketException) {
        return const Failure(AppStrings.networkOfflineError);
      }
      return const Failure(AppStrings.loadReviewError);
    }
  }

  @override
  Future<Result<ReviewOutcome>> reviewSubmission({
    required String submissionId,
    required bool approve,
    int bonusXp = 0,
    String? feedback,
  }) async {
    try {
      final raw = await _client.rpc<Map<String, dynamic>>(
        'review_submission',
        params: {
          'p_id': submissionId,
          'p_approve': approve,
          'p_bonus_xp': approve ? bonusXp : 0,
          'p_feedback': feedback,
        },
      );
      return Success(ReviewOutcome.fromJson(raw));
    } catch (error) {
      if (error is SocketException) {
        return const Failure(AppStrings.networkOfflineError);
      }
      if (error is PostgrestException && error.message.isNotEmpty) {
        return Failure(error.message);
      }
      return const Failure(AppStrings.reviewActionError);
    }
  }
}

/// Offline placeholder when Supabase keys are omitted.
class UnconfiguredMentorReviewRepository implements MentorReviewRepository {
  const UnconfiguredMentorReviewRepository();

  @override
  Future<Result<List<PendingReviewItem>>> fetchPendingQueue() async =>
      Success(List.of(DemoStore.instance.reviewQueue));

  @override
  Future<Result<ReviewOutcome>> reviewSubmission({
    required String submissionId,
    required bool approve,
    int bonusXp = 0,
    String? feedback,
  }) async {
    return Success(
      DemoStore.instance.reviewDemoSubmission(
        submissionId: submissionId,
        approve: approve,
        bonusXp: bonusXp,
        feedback: feedback,
      ),
    );
  }
}
