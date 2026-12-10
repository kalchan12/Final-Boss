import 'package:final_boss/core/supabase/client.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/practice/data/practice_repository.dart';
import 'package:final_boss/features/practice/domain/practice_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final practiceRepositoryProvider = Provider<PracticeRepository>((ref) {
  if (!SupabaseBootstrap.isInitialized) {
    return const UnconfiguredPracticeRepository();
  }
  return SupabasePracticeRepository(Supabase.instance.client);
});

class PracticeSubjectFilter extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? subjectId) => state = subjectId;
}

final practiceSubjectFilterProvider =
    NotifierProvider<PracticeSubjectFilter, String?>(
      PracticeSubjectFilter.new,
    );

class PracticeQuestionsController
    extends AsyncNotifier<List<PracticeQuestion>> {
  @override
  Future<List<PracticeQuestion>> build() async {
    ref.watch(authControllerProvider.select((s) => s.profile?.id));
    final subjectId = ref.watch(practiceSubjectFilterProvider);
    return _load(subjectId);
  }

  Future<List<PracticeQuestion>> _load(String? subjectId) async {
    final res = await ref
        .read(practiceRepositoryProvider)
        .fetchPracticeQuestions(subjectId: subjectId);
    switch (res) {
      case Success(:final data):
        return data;
      case Failure(:final message):
        throw Exception(message);
    }
  }

  Future<void> refresh() async {
    final subjectId = ref.read(practiceSubjectFilterProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _load(subjectId));
  }

  void markAttempted(String questionId, {required bool correct}) {
    final current = state.asData?.value;
    if (current == null) return;
    state = AsyncData([
      for (final q in current)
        if (q.id == questionId)
          q.copyWith(
            attempted: true,
            alreadyCorrect: q.alreadyCorrect || correct,
          )
        else
          q,
    ]);
  }
}

final practiceQuestionsProvider =
    AsyncNotifierProvider<PracticeQuestionsController, List<PracticeQuestion>>(
      PracticeQuestionsController.new,
      retry: (_, _) => null,
    );

class MentorQuestionsController extends AsyncNotifier<List<PracticeQuestion>> {
  @override
  Future<List<PracticeQuestion>> build() {
    ref.watch(authControllerProvider.select((s) => s.profile?.id));
    return _load();
  }

  Future<List<PracticeQuestion>> _load() async {
    final res = await ref
        .read(practiceRepositoryProvider)
        .fetchMentorQuestions();
    switch (res) {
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

  Future<Result<PracticeQuestion>> createQuestion(
    CreateQuestionInput input,
  ) async {
    final res = await ref
        .read(practiceRepositoryProvider)
        .createQuestion(input);
    if (!ref.mounted) return res;
    if (res case Success(:final data)) {
      final current = state.asData?.value ?? const <PracticeQuestion>[];
      state = AsyncData([data, ...current]);
    }
    return res;
  }

  Future<Result<void>> deleteQuestion(String questionId) async {
    final res = await ref
        .read(practiceRepositoryProvider)
        .deleteQuestion(questionId);
    if (!ref.mounted) return res;
    if (res is Success<void>) {
      final current = state.asData?.value ?? const <PracticeQuestion>[];
      state = AsyncData(current.where((q) => q.id != questionId).toList());
    }
    return res;
  }
}

final mentorQuestionsProvider =
    AsyncNotifierProvider<MentorQuestionsController, List<PracticeQuestion>>(
      MentorQuestionsController.new,
      retry: (_, _) => null,
    );
