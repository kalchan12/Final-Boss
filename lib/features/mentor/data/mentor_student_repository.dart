import 'dart:io';

import 'package:final_boss/core/demo/demo_store.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/mentor/domain/mentor_student_models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Contract for managing the mentor's students.
abstract class MentorStudentRepository {
  Future<Result<List<StudentSummary>>> fetchStudents();

  Future<Result<StudentSummary>> createStudent(CreateStudentInput input);

  Future<Result<void>> resetStudentPassword({
    required String studentId,
    required String newPassword,
  });

  Future<Result<void>> deleteStudent(String studentId);
}

/// Supabase-backed repository calling `profiles` and the `create-student` / `manage-student` Edge Functions.
class SupabaseMentorStudentRepository implements MentorStudentRepository {
  SupabaseMentorStudentRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Result<List<StudentSummary>>> fetchStudents() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return const Failure(AppStrings.authGenericError);
    }

    try {
      final rows = await _client
          .from('profiles')
          .select('id, display_name, nickname, avatar_key, avatar_path, timezone')
          .eq('role', 'student')
          .eq('mentor_id', user.id)
          .order('created_at', ascending: true);

      final students = rows.map(StudentSummary.fromJson).toList();
      return Success(students);
    } catch (error) {
      return Failure(_mapError(error, fallback: AppStrings.loadStudentsError));
    }
  }

  @override
  Future<Result<StudentSummary>> createStudent(CreateStudentInput input) async {
    try {
      final response = await _client.functions.invoke(
        'create-student',
        body: input.toJson(),
      );

      final data = response.data;
      if (data is Map<String, dynamic>) {
        final serverError = data['error'];
        if (serverError is String && serverError.isNotEmpty) {
          return Failure(serverError);
        }
        final studentJson = data['student'];
        if (studentJson is Map<String, dynamic>) {
          return Success(StudentSummary.fromJson(studentJson));
        }
      }

      return const Failure(AppStrings.createStudentError);
    } catch (error) {
      return Failure(_mapError(error, fallback: AppStrings.createStudentError));
    }
  }

  @override
  Future<Result<void>> resetStudentPassword({
    required String studentId,
    required String newPassword,
  }) async {
    try {
      final response = await _client.functions.invoke(
        'manage-student',
        body: {
          'action': 'reset_password',
          'student_id': studentId,
          'password': newPassword,
        },
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final serverError = data['error'];
        if (serverError is String && serverError.isNotEmpty) {
          return Failure(serverError);
        }
      }
      return const Success(null);
    } catch (error) {
      return Failure(
        _mapError(error, fallback: AppStrings.resetPasswordError),
      );
    }
  }

  @override
  Future<Result<void>> deleteStudent(String studentId) async {
    try {
      final response = await _client.functions.invoke(
        'manage-student',
        body: {
          'action': 'delete_student',
          'student_id': studentId,
        },
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        final serverError = data['error'];
        if (serverError is String && serverError.isNotEmpty) {
          return Failure(serverError);
        }
      }
      return const Success(null);
    } catch (error) {
      return Failure(
        _mapError(error, fallback: AppStrings.deleteStudentError),
      );
    }
  }

  String _mapError(Object error, {required String fallback}) {
    if (error is SocketException) {
      return AppStrings.networkOfflineError;
    }
    if (error is FunctionException) {
      final details = error.details;
      if (details is Map && details['error'] is String) {
        return details['error'] as String;
      }
      return fallback;
    }
    if (error is PostgrestException) {
      return fallback;
    }
    return fallback;
  }
}

/// Used when Supabase environment keys are not provided via `--dart-define`.
class UnconfiguredMentorStudentRepository implements MentorStudentRepository {
  const UnconfiguredMentorStudentRepository();

  @override
  Future<Result<List<StudentSummary>>> fetchStudents() async {
    return Success(List.of(DemoStore.instance.students));
  }

  @override
  Future<Result<StudentSummary>> createStudent(CreateStudentInput input) async {
    final created = StudentSummary(
      id: 'demo-stu-${DemoStore.instance.students.length + 1}',
      displayName: input.displayName.trim(),
      nickname: input.nickname.trim(),
      avatarKey: 'lion',
      timezone: 'Africa/Addis_Ababa',
    );
    DemoStore.instance.students.add(created);
    return Success(created);
  }

  @override
  Future<Result<void>> resetStudentPassword({
    required String studentId,
    required String newPassword,
  }) async {
    if (newPassword.length < 8) {
      return const Failure(AppStrings.passwordTooShortError);
    }
    return const Success(null);
  }

  @override
  Future<Result<void>> deleteStudent(String studentId) async {
    DemoStore.instance.deleteDemoStudent(studentId);
    return const Success(null);
  }
}
