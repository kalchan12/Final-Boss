import 'dart:io';

import 'package:final_boss/core/demo/demo_store.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/utils/date_helpers.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/submissions/data/image_processor.dart';
import 'package:final_boss/features/submissions/domain/submission.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Contract for student worksheet uploads and history.
abstract class SubmissionsRepository {
  Future<Result<List<Submission>>> fetchMySubmissions();

  Future<Result<Submission>> submitWork({
    required ProcessedPhoto photo,
    String? subjectId,
    String? blockId,
    String? note,
    WorkSource workSource = WorkSource.schoolWorksheet,
  });
}

/// Supabase Storage (`submissions` private bucket) + `submit_work` RPC repo.
class SupabaseSubmissionsRepository implements SubmissionsRepository {
  SupabaseSubmissionsRepository(this._client);

  final SupabaseClient _client;
  static const String bucketName = 'submissions';

  @override
  Future<Result<List<Submission>>> fetchMySubmissions() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return const Failure(AppStrings.authGenericError);
    }

    try {
      final rows = await _client
          .from('submissions')
          .select(
            'id, student_id, subject_id, block_id, storage_path, note, '
            'work_source, status, feedback, bonus_xp, created_at, reviewed_at, '
            'subjects(name)',
          )
          .eq('student_id', user.id)
          .order('created_at', ascending: false);

      return Success(rows.map(Submission.fromJson).toList());
    } catch (error) {
      if (error is SocketException) {
        return const Failure(AppStrings.networkOfflineError);
      }
      return const Failure(AppStrings.loadSubmissionsError);
    }
  }

  @override
  Future<Result<Submission>> submitWork({
    required ProcessedPhoto photo,
    String? subjectId,
    String? blockId,
    String? note,
    WorkSource workSource = WorkSource.schoolWorksheet,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return const Failure(AppStrings.authGenericError);
    }

    final objectPath = '${user.id}/${DateHelpers.generateUuidV4()}.jpg';

    try {
      await _client.storage
          .from(bucketName)
          .uploadBinary(
            objectPath,
            photo.bytes,
            fileOptions: const FileOptions(
              contentType: 'image/jpeg',
              upsert: false,
            ),
          );
    } catch (error) {
      if (error is SocketException) {
        return const Failure(AppStrings.networkOfflineError);
      }
      return const Failure(AppStrings.uploadError);
    }

    try {
      final raw = await _client.rpc<Map<String, dynamic>>(
        'submit_work',
        params: {
          'p_storage_path': objectPath,
          'p_image_hash': photo.sha256Hex,
          'p_subject_id': subjectId,
          'p_block_id': blockId,
          'p_note': note,
          'p_work_source': workSource.apiValue,
        },
      );
      return Success(Submission.fromJson(raw));
    } catch (error) {
      // Clean up orphaned storage object if RPC rejected the submission.
      try {
        await _client.storage.from(bucketName).remove([objectPath]);
      } catch (_) {}

      if (error is SocketException) {
        return const Failure(AppStrings.networkOfflineError);
      }
      if (error is PostgrestException && error.message.isNotEmpty) {
        return Failure(error.message);
      }
      return const Failure(AppStrings.uploadError);
    }
  }
}

/// Offline placeholder repository when Supabase keys are omitted.
class UnconfiguredSubmissionsRepository implements SubmissionsRepository {
  const UnconfiguredSubmissionsRepository();

  @override
  Future<Result<List<Submission>>> fetchMySubmissions() async =>
      Success(List.of(DemoStore.instance.submissions));

  @override
  Future<Result<Submission>> submitWork({
    required ProcessedPhoto photo,
    String? subjectId,
    String? blockId,
    String? note,
    WorkSource workSource = WorkSource.schoolWorksheet,
  }) async {
    return Success(
      DemoStore.instance.addDemoSubmission(
        imageHash: photo.sha256Hex,
        subjectId: subjectId,
        note: note,
        workSource: workSource,
      ),
    );
  }
}
