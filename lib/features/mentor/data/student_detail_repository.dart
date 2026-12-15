import 'dart:io';

import 'package:final_boss/core/demo/demo_store.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/supabase/client.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/mentor/domain/student_detail_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Contract for fetching detailed student adherence/XP history and editing settings.
abstract class StudentDetailRepository {
  Future<Result<StudentDetailData>> fetchDetail(String studentId);

  Future<Result<void>> updateSettings({
    required String studentId,
    String? examDate,
    required int weeklySubmissionTarget,
    required double baselineReadiness,
    double? finalExamScore,
  });
}

class SupabaseStudentDetailRepository implements StudentDetailRepository {
  SupabaseStudentDetailRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Result<StudentDetailData>> fetchDetail(String studentId) async {
    try {
      final raw = await _client.rpc<Map<String, dynamic>>(
        'get_student_detail',
        params: {'p_student_id': studentId},
      );
      return Success(StudentDetailData.fromJson(raw));
    } catch (error) {
      if (error is SocketException) {
        return const Failure(AppStrings.networkOfflineError);
      }
      return const Failure(AppStrings.loadDashboardError);
    }
  }

  @override
  Future<Result<void>> updateSettings({
    required String studentId,
    String? examDate,
    required int weeklySubmissionTarget,
    required double baselineReadiness,
    double? finalExamScore,
  }) async {
    try {
      await _client.rpc<Map<String, dynamic>>(
        'update_student_settings',
        params: {
          'p_student_id': studentId,
          'p_exam_date': examDate,
          'p_weekly_submission_target': weeklySubmissionTarget,
          'p_baseline_readiness': baselineReadiness,
          'p_final_exam_score': finalExamScore,
        },
      );
      return const Success(null);
    } catch (error) {
      if (error is SocketException) {
        return const Failure(AppStrings.networkOfflineError);
      }
      return const Failure(AppStrings.savePrizeError);
    }
  }
}

class UnconfiguredStudentDetailRepository implements StudentDetailRepository {
  const UnconfiguredStudentDetailRepository();

  @override
  Future<Result<StudentDetailData>> fetchDetail(String studentId) async {
    return Success(DemoStore.instance.buildStudentDetail());
  }

  @override
  Future<Result<void>> updateSettings({
    required String studentId,
    String? examDate,
    required int weeklySubmissionTarget,
    required double baselineReadiness,
    double? finalExamScore,
  }) async {
    final store = DemoStore.instance;
    store.examDateIso = examDate;
    store.weeklyTarget = weeklySubmissionTarget;
    store.baselineReadiness = baselineReadiness;
    store.finalExamScore = finalExamScore;
    return const Success(null);
  }
}

final studentDetailRepositoryProvider = Provider<StudentDetailRepository>((
  ref,
) {
  if (!SupabaseBootstrap.isInitialized) {
    return const UnconfiguredStudentDetailRepository();
  }
  return SupabaseStudentDetailRepository(Supabase.instance.client);
});

final studentDetailProvider = FutureProvider.family<StudentDetailData, String>((
  ref,
  studentId,
) async {
  ref.watch(authControllerProvider.select((s) => s.profile?.id));
  final repo = ref.read(studentDetailRepositoryProvider);
  final result = await repo.fetchDetail(studentId);
  switch (result) {
    case Success(:final data):
      return data;
    case Failure(:final message):
      throw Exception(message);
  }
}, retry: (_, _) => null);
