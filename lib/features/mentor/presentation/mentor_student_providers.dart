import 'package:final_boss/core/supabase/client.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/mentor/data/mentor_student_repository.dart';
import 'package:final_boss/features/mentor/domain/mentor_student_models.dart';
import 'package:final_boss/features/mentor/presentation/mentor_dashboard_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final mentorStudentRepositoryProvider = Provider<MentorStudentRepository>((
  ref,
) {
  if (!SupabaseBootstrap.isInitialized) {
    return const UnconfiguredMentorStudentRepository();
  }
  return SupabaseMentorStudentRepository(Supabase.instance.client);
});

class MentorStudentsController extends AsyncNotifier<List<StudentSummary>> {
  @override
  Future<List<StudentSummary>> build() async {
    ref.watch(authControllerProvider.select((s) => s.profile?.id));
    return _load();
  }

  Future<List<StudentSummary>> _load() async {
    final repo = ref.read(mentorStudentRepositoryProvider);
    final result = await repo.fetchStudents();
    switch (result) {
      case Success(:final data):
        return data;
      case Failure(:final message):
        throw Exception(message);
    }
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_load);
  }

  Future<Result<StudentSummary>> createStudent(CreateStudentInput input) async {
    final repo = ref.read(mentorStudentRepositoryProvider);
    final result = await repo.createStudent(input);
    if (!ref.mounted) return result;

    if (result case Success(:final data)) {
      final current = state.asData?.value ?? const <StudentSummary>[];
      state = AsyncData([...current, data]);
      ref.invalidate(mentorDashboardProvider);
    }
    return result;
  }

  Future<Result<void>> resetPassword({
    required String studentId,
    required String newPassword,
  }) async {
    final repo = ref.read(mentorStudentRepositoryProvider);
    return repo.resetStudentPassword(
      studentId: studentId,
      newPassword: newPassword,
    );
  }

  Future<Result<void>> deleteStudent(String studentId) async {
    final repo = ref.read(mentorStudentRepositoryProvider);
    final result = await repo.deleteStudent(studentId);
    if (!ref.mounted) return result;

    if (result is Success<void>) {
      final current = state.asData?.value ?? const <StudentSummary>[];
      state = AsyncData(current.where((s) => s.id != studentId).toList());
      ref.invalidate(mentorDashboardProvider);
    }
    return result;
  }
}

final mentorStudentsProvider =
    AsyncNotifierProvider<MentorStudentsController, List<StudentSummary>>(
      MentorStudentsController.new,
      retry: (_, _) => null,
    );
