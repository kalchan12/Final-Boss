import 'dart:io';

import 'package:final_boss/core/demo/demo_store.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/practice/domain/practice_models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract class PracticeRepository {
  Future<Result<List<PracticeQuestion>>> fetchPracticeQuestions({
    String? subjectId,
  });

  Future<Result<QuestionAttemptOutcome>> submitAttempt({
    required String questionId,
    required int chosenIndex,
  });

  Future<Result<List<PracticeQuestion>>> fetchMentorQuestions();

  Future<Result<PracticeQuestion>> createQuestion(CreateQuestionInput input);

  Future<Result<void>> deleteQuestion(String questionId);
}

class UnconfiguredPracticeRepository implements PracticeRepository {
  const UnconfiguredPracticeRepository();

  @override
  Future<Result<List<PracticeQuestion>>> fetchPracticeQuestions({
    String? subjectId,
  }) async {
    final store = DemoStore.instance;
    final list = store.questions
        .where((q) => subjectId == null || q.subjectId == subjectId)
        .map(
          (q) => PracticeQuestion(
            id: q.id,
            subjectId: q.subjectId,
            subjectName: q.subjectName,
            subjectColor: q.subjectColor,
            text: q.text,
            options: q.options,
            attempted: store.attemptedQuestionIds.contains(q.id),
            alreadyCorrect: store.answeredCorrectQuestionIds.contains(q.id),
          ),
        )
        .toList();
    return Success(list);
  }

  @override
  Future<Result<QuestionAttemptOutcome>> submitAttempt({
    required String questionId,
    required int chosenIndex,
  }) async {
    return Success(
      DemoStore.instance.submitDemoAttempt(
        questionId: questionId,
        chosenIndex: chosenIndex,
      ),
    );
  }

  @override
  Future<Result<List<PracticeQuestion>>> fetchMentorQuestions() async =>
      Success(List.of(DemoStore.instance.questions));

  @override
  Future<Result<PracticeQuestion>> createQuestion(
    CreateQuestionInput input,
  ) async {
    final store = DemoStore.instance;
    final sub = store.subjects
        .where((s) => s.id == input.subjectId)
        .firstOrNull;
    final created = PracticeQuestion(
      id: 'demo-q-${DateTime.now().microsecondsSinceEpoch}',
      subjectId: input.subjectId,
      subjectName: sub?.name,
      subjectColor: sub?.colorHex,
      text: input.text,
      options: input.options,
      correctIndex: input.correctIndex,
      explanation: input.explanation,
    );
    store.questions.insert(0, created);
    return Success(created);
  }

  @override
  Future<Result<void>> deleteQuestion(String questionId) async {
    DemoStore.instance.questions.removeWhere((q) => q.id == questionId);
    return const Success(null);
  }
}

class SupabasePracticeRepository implements PracticeRepository {
  SupabasePracticeRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Result<List<PracticeQuestion>>> fetchPracticeQuestions({
    String? subjectId,
  }) async {
    try {
      final raw = await _client.rpc(
        'get_practice_questions',
        params: {'p_subject_id': subjectId},
      );
      final list = (raw as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(PracticeQuestion.fromStudentJson)
          .toList();
      return Success(list);
    } catch (e) {
      return Failure(_mapError(e, AppStrings.loadPracticeError));
    }
  }

  @override
  Future<Result<QuestionAttemptOutcome>> submitAttempt({
    required String questionId,
    required int chosenIndex,
  }) async {
    try {
      final raw = await _client.rpc(
        'submit_question_attempt',
        params: {'p_question_id': questionId, 'p_chosen_index': chosenIndex},
      );
      return Success(
        QuestionAttemptOutcome.fromJson(raw as Map<String, dynamic>),
      );
    } catch (e) {
      return Failure(_mapError(e, AppStrings.loadPracticeError));
    }
  }

  @override
  Future<Result<List<PracticeQuestion>>> fetchMentorQuestions() async {
    try {
      final rows = await _client
          .from('questions')
          .select(
            'id, subject_id, text, options, correct_index, explanation, subjects(name, color)',
          )
          .order('created_at', ascending: false);

      final list = (rows as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(PracticeQuestion.fromMentorJson)
          .toList();
      return Success(list);
    } catch (e) {
      return Failure(_mapError(e, AppStrings.loadPracticeError));
    }
  }

  @override
  Future<Result<PracticeQuestion>> createQuestion(
    CreateQuestionInput input,
  ) async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) {
        return const Failure(AppStrings.authGenericError);
      }
      final row = await _client
          .from('questions')
          .insert(input.toRowJson(user.id))
          .select(
            'id, subject_id, text, options, correct_index, explanation, subjects(name, color)',
          )
          .single();
      return Success(PracticeQuestion.fromMentorJson(row));
    } catch (e) {
      return Failure(_mapError(e, AppStrings.authGenericError));
    }
  }

  @override
  Future<Result<void>> deleteQuestion(String questionId) async {
    try {
      await _client.from('questions').delete().eq('id', questionId);
      return const Success(null);
    } catch (e) {
      return Failure(_mapError(e, AppStrings.authGenericError));
    }
  }

  String _mapError(Object error, String fallback) {
    if (error is SocketException) {
      return AppStrings.networkOfflineError;
    }
    if (error is PostgrestException && error.message.isNotEmpty) {
      return error.message;
    }
    return fallback;
  }
}
