import 'dart:io';

import 'package:final_boss/core/demo/demo_store.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/utils/date_helpers.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/plan/domain/study_block.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Contract for reading and mutating student study blocks.
abstract class PlanRepository {
  Future<Result<List<StudyBlock>>> fetchWeekBlocks(DateTime weekMonday);

  Future<Result<List<StudyBlock>>> createBlock(StudyBlockDraft draft);

  Future<Result<StudyBlock>> updateBlock({
    required String blockId,
    required StudyBlockDraft draft,
  });

  Future<Result<void>> deleteBlock(String blockId);
}

/// Supabase-backed implementation of [PlanRepository] guarded by RLS.
class SupabasePlanRepository implements PlanRepository {
  SupabasePlanRepository(this._client);

  final SupabaseClient _client;

  static const int repeatWeeksCount = 4;

  @override
  Future<Result<List<StudyBlock>>> fetchWeekBlocks(DateTime weekMonday) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return const Failure(AppStrings.authGenericError);
    }

    final start = DateHelpers.toIsoDate(weekMonday);
    final end = DateHelpers.toIsoDate(weekMonday.add(const Duration(days: 6)));

    try {
      final rows = await _client
          .from('study_blocks')
          .select(
            'id, student_id, subject_id, title, planned_date, start_time, '
            'duration_min, series_id, created_by',
          )
          .eq('student_id', user.id)
          .gte('planned_date', start)
          .lte('planned_date', end)
          .order('planned_date', ascending: true)
          .order('start_time', ascending: true);

      return Success(rows.map(StudyBlock.fromJson).toList());
    } catch (error) {
      return Failure(_mapError(error, AppStrings.loadPlanError));
    }
  }

  @override
  Future<Result<List<StudyBlock>>> createBlock(StudyBlockDraft draft) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return const Failure(AppStrings.authGenericError);
    }

    final count = draft.repeatWeekly ? repeatWeeksCount : 1;
    final seriesId = draft.repeatWeekly ? DateHelpers.generateUuidV4() : null;

    final payloads = [
      for (var i = 0; i < count; i++)
        {
          'student_id': user.id,
          'subject_id': draft.subjectId,
          'title': draft.title.trim(),
          'planned_date': DateHelpers.toIsoDate(
            draft.plannedDate.add(Duration(days: 7 * i)),
          ),
          'start_time': draft.startTime,
          'duration_min': draft.durationMin,
          'series_id': ?seriesId,
          'created_by': user.id,
        },
    ];

    try {
      final rows = await _client
          .from('study_blocks')
          .insert(payloads)
          .select(
            'id, student_id, subject_id, title, planned_date, start_time, '
            'duration_min, series_id, created_by',
          );

      return Success(rows.map(StudyBlock.fromJson).toList());
    } catch (error) {
      return Failure(_mapError(error, AppStrings.saveBlockError));
    }
  }

  @override
  Future<Result<StudyBlock>> updateBlock({
    required String blockId,
    required StudyBlockDraft draft,
  }) async {
    try {
      final row = await _client
          .from('study_blocks')
          .update({
            'subject_id': draft.subjectId,
            'title': draft.title.trim(),
            'planned_date': DateHelpers.toIsoDate(draft.plannedDate),
            'start_time': draft.startTime,
            'duration_min': draft.durationMin,
          })
          .eq('id', blockId)
          .select(
            'id, student_id, subject_id, title, planned_date, start_time, '
            'duration_min, series_id, created_by',
          )
          .single();

      return Success(StudyBlock.fromJson(row));
    } catch (error) {
      return Failure(_mapError(error, AppStrings.saveBlockError));
    }
  }

  @override
  Future<Result<void>> deleteBlock(String blockId) async {
    try {
      await _client.from('study_blocks').delete().eq('id', blockId);
      return const Success(null);
    } catch (error) {
      return Failure(_mapError(error, AppStrings.deleteBlockError));
    }
  }

  String _mapError(Object error, String fallback) {
    if (error is SocketException) {
      return AppStrings.networkOfflineError;
    }
    if (error is PostgrestException) {
      if (error.message.toLowerCase().contains('row-level security')) {
        return AppStrings.pastBlockReadOnlyError;
      }
      if (error.message.isNotEmpty) {
        return error.message;
      }
    }
    return fallback;
  }
}

/// Offline placeholder repository when Supabase keys are missing.
class UnconfiguredPlanRepository implements PlanRepository {
  const UnconfiguredPlanRepository();

  @override
  Future<Result<List<StudyBlock>>> fetchWeekBlocks(DateTime weekMonday) async {
    final start = DateHelpers.toIsoDate(weekMonday);
    final end = DateHelpers.toIsoDate(weekMonday.add(const Duration(days: 6)));
    return Success(
      DemoStore.instance.blocks
          .where(
            (b) =>
                b.plannedDate.compareTo(start) >= 0 &&
                b.plannedDate.compareTo(end) <= 0,
          )
          .toList(),
    );
  }

  @override
  Future<Result<List<StudyBlock>>> createBlock(StudyBlockDraft draft) async {
    try {
      return Success(DemoStore.instance.createDemoBlocks(draft));
    } on StateError catch (err) {
      return Failure(err.message);
    }
  }

  @override
  Future<Result<StudyBlock>> updateBlock({
    required String blockId,
    required StudyBlockDraft draft,
  }) async {
    try {
      return Success(
        DemoStore.instance.updateDemoBlock(blockId: blockId, draft: draft),
      );
    } on StateError catch (err) {
      return Failure(err.message);
    }
  }

  @override
  Future<Result<void>> deleteBlock(String blockId) async {
    try {
      DemoStore.instance.deleteDemoBlock(blockId);
      return const Success(null);
    } on StateError catch (err) {
      return Failure(err.message);
    }
  }
}
