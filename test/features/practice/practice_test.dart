import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_theme.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/mentor/presentation/mentor_questions_screen.dart';
import 'package:final_boss/features/practice/data/practice_repository.dart';
import 'package:final_boss/features/practice/domain/practice_models.dart';
import 'package:final_boss/features/practice/presentation/practice_providers.dart';
import 'package:final_boss/features/practice/presentation/practice_screen.dart';
import 'package:final_boss/features/subjects/data/subject_repository.dart';
import 'package:final_boss/features/subjects/domain/subject.dart';
import 'package:final_boss/features/subjects/presentation/subject_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeSubjectRepository implements SubjectRepository {
  @override
  Future<Result<List<Subject>>> fetchSubjects() async {
    return const Success([
      Subject(
        id: 'sub-math',
        mentorId: 'mentor-1',
        name: 'Math',
        colorHex: '#7C5CFF',
        iconKey: 'calculate',
      ),
    ]);
  }

  @override
  Future<Result<Subject>> createSubject({
    required String name,
    required String colorHex,
    required String iconKey,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<Result<List<Subject>>> seedStarterSubjects() async {
    throw UnimplementedError();
  }

  @override
  Future<Result<void>> deleteSubject(String subjectId) async {
    throw UnimplementedError();
  }
}

class _FakePracticeRepository implements PracticeRepository {
  _FakePracticeRepository({List<PracticeQuestion>? initial})
    : _items = List<PracticeQuestion>.from(initial ?? const []);

  final List<PracticeQuestion> _items;
  final Set<String> _mastered = <String>{};

  @override
  Future<Result<List<PracticeQuestion>>> fetchMentorQuestions() async {
    return Success(List<PracticeQuestion>.unmodifiable(_items));
  }

  @override
  Future<Result<PracticeQuestion>> createQuestion(
    CreateQuestionInput input,
  ) async {
    final created = PracticeQuestion(
      id: 'q-${_items.length + 1}',
      subjectId: input.subjectId,
      subjectName: input.subjectId != null ? 'Math' : null,
      subjectColor: input.subjectId != null ? '#7C5CFF' : null,
      text: input.text.trim(),
      options: input.options,
      correctIndex: input.correctIndex,
      explanation: input.explanation,
    );
    _items.insert(0, created);
    return Success(created);
  }

  @override
  Future<Result<void>> deleteQuestion(String questionId) async {
    _items.removeWhere((q) => q.id == questionId);
    return const Success(null);
  }

  @override
  Future<Result<List<PracticeQuestion>>> fetchPracticeQuestions({
    String? subjectId,
  }) async {
    final filtered = _items
        .where((q) => subjectId == null || q.subjectId == subjectId)
        .map(
          (q) => PracticeQuestion(
            id: q.id,
            subjectId: q.subjectId,
            subjectName: q.subjectName,
            subjectColor: q.subjectColor,
            text: q.text,
            options: q.options,
            attempted: _mastered.contains(q.id),
            alreadyCorrect: _mastered.contains(q.id),
          ),
        )
        .toList();
    return Success(filtered);
  }

  @override
  Future<Result<QuestionAttemptOutcome>> submitAttempt({
    required String questionId,
    required int chosenIndex,
  }) async {
    final q = _items.firstWhere((e) => e.id == questionId);
    final correctIdx = q.correctIndex ?? 0;
    final isCorrect = chosenIndex == correctIdx;
    var xpGained = 0;
    if (isCorrect && _mastered.add(questionId)) {
      xpGained = 5;
    }
    return Success(
      QuestionAttemptOutcome(
        correct: isCorrect,
        correctIndex: correctIdx,
        explanation: q.explanation ?? '',
        xpGained: xpGained,
        totalXp: 105,
        level: 2,
      ),
    );
  }
}

void main() {
  testWidgets('MentorQuestionsScreen adds an MCQ and displays it', (
    tester,
  ) async {
    final repo = _FakePracticeRepository();
    final subjectRepo = _FakeSubjectRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          practiceRepositoryProvider.overrideWithValue(repo),
          subjectRepositoryProvider.overrideWithValue(subjectRepo),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const MentorQuestionsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.mentorQuestionsEmptyTitle), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add_rounded).first);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'What is the derivative of x^2?',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'x');
    await tester.enterText(find.byType(TextFormField).at(2), '2x');
    await tester.enterText(find.byType(TextFormField).at(3), 'x^2');
    await tester.enterText(find.byType(TextFormField).at(4), '2');

    await tester.ensureVisible(find.text('B'));
    await tester.tap(find.text('B'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byType(TextFormField).at(5));
    await tester.enterText(
      find.byType(TextFormField).at(5),
      'Power rule: d/dx(x^2) = 2x.',
    );

    await tester.ensureVisible(find.text(AppStrings.saveQuestionButton));
    await tester.tap(find.text(AppStrings.saveQuestionButton));
    await tester.pumpAndSettle();

    expect(find.text('What is the derivative of x^2?'), findsOneWidget);
    expect(
      find.text('${AppStrings.correctOptionLabel}: B: 2x'),
      findsOneWidget,
    );
  });

  testWidgets('PracticeScreen grades MCQ choice and shows XP + explanation', (
    tester,
  ) async {
    final repo = _FakePracticeRepository(
      initial: [
        const PracticeQuestion(
          id: 'q-1',
          subjectId: 'sub-math',
          subjectName: 'Math',
          subjectColor: '#7C5CFF',
          text: 'Solve: 3x = 12',
          options: ['2', '3', '4', '6'],
          correctIndex: 2,
          explanation: 'Divide both sides by 3: x = 4.',
        ),
      ],
    );
    final subjectRepo = _FakeSubjectRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          practiceRepositoryProvider.overrideWithValue(repo),
          subjectRepositoryProvider.overrideWithValue(subjectRepo),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const PracticeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Solve: 3x = 12'), findsOneWidget);

    await tester.tap(find.text('4'));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.correctAnswerBanner), findsOneWidget);
    expect(find.text('+5 XP'), findsOneWidget);
    expect(find.text('Divide both sides by 3: x = 4.'), findsOneWidget);
    expect(find.text(AppStrings.alreadyMasteredTag), findsOneWidget);
  });
}
