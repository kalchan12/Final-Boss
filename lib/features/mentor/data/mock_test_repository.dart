import 'dart:io';

import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/mentor/domain/mock_test_models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Contract for reading and recording student mock tests.
abstract class MockTestRepository {
  Future<Result<List<MockTest>>> fetchMockTests(String studentId);

  Future<Result<MockTestOutcome>> addMockTest(AddMockTestInput input);
}

/// Supabase-backed repository for `mock_tests` and `add_mock_test` RPC.
class SupabaseMockTestRepository implements MockTestRepository {
  SupabaseMockTestRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Result<List<MockTest>>> fetchMockTests(String studentId) async {
    try {
      final rows = await _client
          .from('mock_tests')
          .select(
            'id, student_id, subject_id, title, taken_on, score_pct, notes, '
            'subjects(name)',
          )
          .eq('student_id', studentId)
          .order('taken_on', ascending: false)
          .order('created_at', ascending: false);

      return Success(rows.map(MockTest.fromJson).toList());
    } catch (error) {
      if (error is SocketException) {
        return const Failure(AppStrings.networkOfflineError);
      }
      return const Failure(AppStrings.loadMockTestsError);
    }
  }

  @override
  Future<Result<MockTestOutcome>> addMockTest(AddMockTestInput input) async {
    try {
      final raw = await _client.rpc<Map<String, dynamic>>(
        'add_mock_test',
        params: {
          'p_student_id': input.studentId,
          'p_title': input.title.trim(),
          'p_taken_on': input.takenOn,
          'p_score_pct': input.scorePct,
          'p_subject_id': input.subjectId,
          'p_notes': input.notes,
        },
      );
      return Success(MockTestOutcome.fromJson(raw));
    } catch (error) {
      if (error is SocketException) {
        return const Failure(AppStrings.networkOfflineError);
      }
      if (error is PostgrestException && error.message.isNotEmpty) {
        return Failure(error.message);
      }
      return const Failure(AppStrings.saveMockTestError);
    }
  }
}

/// Offline placeholder when Supabase keys are omitted.
class UnconfiguredMockTestRepository implements MockTestRepository {
  const UnconfiguredMockTestRepository();

  @override
  Future<Result<List<MockTest>>> fetchMockTests(String studentId) async =>
      const Success([]);

  @override
  Future<Result<MockTestOutcome>> addMockTest(AddMockTestInput input) async {
    return const Failure(AppStrings.supabaseMissing);
  }
}
