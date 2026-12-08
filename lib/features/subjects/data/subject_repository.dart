import 'dart:io';

import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/subjects/domain/subject.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Contract for loading and managing subjects.
abstract class SubjectRepository {
  Future<Result<List<Subject>>> fetchSubjects();

  Future<Result<Subject>> createSubject({
    required String name,
    required String colorHex,
    required String iconKey,
  });

  Future<Result<List<Subject>>> seedStarterSubjects();

  Future<Result<void>> deleteSubject(String subjectId);
}

/// Supabase-backed implementation of [SubjectRepository].
class SupabaseSubjectRepository implements SubjectRepository {
  SupabaseSubjectRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Result<List<Subject>>> fetchSubjects() async {
    try {
      final rows = await _client
          .from('subjects')
          .select('id, mentor_id, name, color, icon')
          .order('name', ascending: true);

      return Success(rows.map(Subject.fromJson).toList());
    } catch (error) {
      return Failure(_mapError(error, AppStrings.loadSubjectsError));
    }
  }

  @override
  Future<Result<Subject>> createSubject({
    required String name,
    required String colorHex,
    required String iconKey,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return const Failure(AppStrings.authGenericError);
    }

    try {
      final row = await _client
          .from('subjects')
          .insert({
            'mentor_id': user.id,
            'name': name.trim(),
            'color': colorHex,
            'icon': iconKey,
          })
          .select('id, mentor_id, name, color, icon')
          .single();

      return Success(Subject.fromJson(row));
    } catch (error) {
      if (error is PostgrestException && error.code == '23505') {
        return const Failure(AppStrings.duplicateSubjectError);
      }
      return Failure(_mapError(error, AppStrings.createSubjectError));
    }
  }

  @override
  Future<Result<List<Subject>>> seedStarterSubjects() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      return const Failure(AppStrings.authGenericError);
    }

    try {
      final rows = await _client
          .from('subjects')
          .upsert(
            [
              for (final s in Subject.starterSubjects)
                {
                  'mentor_id': user.id,
                  'name': s.name,
                  'color': s.colorHex,
                  'icon': s.iconKey,
                },
            ],
            onConflict: 'mentor_id,name',
            ignoreDuplicates: true,
          )
          .select('id, mentor_id, name, color, icon');

      return Success(rows.map(Subject.fromJson).toList());
    } catch (error) {
      return Failure(_mapError(error, AppStrings.createSubjectError));
    }
  }

  @override
  Future<Result<void>> deleteSubject(String subjectId) async {
    try {
      await _client.from('subjects').delete().eq('id', subjectId);
      return const Success(null);
    } catch (error) {
      return Failure(_mapError(error, AppStrings.deleteSubjectError));
    }
  }

  String _mapError(Object error, String fallback) {
    if (error is SocketException) {
      return AppStrings.networkOfflineError;
    }
    return fallback;
  }
}

/// Offline placeholder repository when Supabase keys are not set.
class UnconfiguredSubjectRepository implements SubjectRepository {
  const UnconfiguredSubjectRepository();

  @override
  Future<Result<List<Subject>>> fetchSubjects() async => const Success([]);

  @override
  Future<Result<Subject>> createSubject({
    required String name,
    required String colorHex,
    required String iconKey,
  }) async {
    return const Failure(AppStrings.supabaseMissing);
  }

  @override
  Future<Result<List<Subject>>> seedStarterSubjects() async {
    return const Failure(AppStrings.supabaseMissing);
  }

  @override
  Future<Result<void>> deleteSubject(String subjectId) async {
    return const Failure(AppStrings.supabaseMissing);
  }
}
