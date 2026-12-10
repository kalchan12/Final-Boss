import 'package:final_boss/core/supabase/client.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/subjects/data/subject_repository.dart';
import 'package:final_boss/features/subjects/domain/subject.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final subjectRepositoryProvider = Provider<SubjectRepository>((ref) {
  if (!SupabaseBootstrap.isInitialized) {
    return const UnconfiguredSubjectRepository();
  }
  return SupabaseSubjectRepository(Supabase.instance.client);
});

class SubjectsController extends AsyncNotifier<List<Subject>> {
  @override
  Future<List<Subject>> build() {
    ref.watch(authControllerProvider.select((s) => s.profile?.id));
    return _load();
  }

  Future<List<Subject>> _load() async {
    final repo = ref.read(subjectRepositoryProvider);
    final result = await repo.fetchSubjects();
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

  Future<Result<Subject>> createSubject({
    required String name,
    required String colorHex,
    required String iconKey,
  }) async {
    final repo = ref.read(subjectRepositoryProvider);
    final result = await repo.createSubject(
      name: name,
      colorHex: colorHex,
      iconKey: iconKey,
    );
    if (!ref.mounted) return result;

    if (result case Success(:final data)) {
      final current = state.asData?.value ?? const <Subject>[];
      final updated = [...current, data]
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      state = AsyncData(updated);
    }
    return result;
  }

  Future<Result<List<Subject>>> seedStarterSubjects() async {
    final repo = ref.read(subjectRepositoryProvider);
    final result = await repo.seedStarterSubjects();
    if (!ref.mounted) return result;

    if (result is Success<List<Subject>>) {
      await refresh();
    }
    return result;
  }

  Future<Result<void>> deleteSubject(String subjectId) async {
    final repo = ref.read(subjectRepositoryProvider);
    final result = await repo.deleteSubject(subjectId);
    if (!ref.mounted) return result;

    if (result is Success<void>) {
      final current = state.asData?.value ?? const <Subject>[];
      state = AsyncData(
        current.where((subject) => subject.id != subjectId).toList(),
      );
    }
    return result;
  }
}

final subjectsProvider =
    AsyncNotifierProvider<SubjectsController, List<Subject>>(
      SubjectsController.new,
      retry: (_, _) => null,
    );
