import 'dart:async';
import 'dart:typed_data';

import 'package:final_boss/core/router/app_router.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_theme.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/data/auth_repository.dart';
import 'package:final_boss/features/auth/domain/user_profile.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/home/data/home_repository.dart';
import 'package:final_boss/features/home/domain/home_summary.dart';
import 'package:final_boss/features/home/presentation/home_providers.dart';
import 'package:final_boss/features/home/presentation/student_home_screen.dart';
import 'package:final_boss/features/mentor/data/mentor_student_repository.dart';
import 'package:final_boss/features/mentor/domain/mentor_student_models.dart';
import 'package:final_boss/features/mentor/presentation/mentor_questions_screen.dart';
import 'package:final_boss/features/mentor/presentation/mentor_student_providers.dart';
import 'package:final_boss/features/mentor/presentation/mentor_students_screen.dart';
import 'package:final_boss/features/practice/data/practice_repository.dart';
import 'package:final_boss/features/practice/domain/practice_models.dart';
import 'package:final_boss/features/practice/presentation/practice_providers.dart';
import 'package:final_boss/features/subjects/data/subject_repository.dart';
import 'package:final_boss/features/subjects/domain/subject.dart';
import 'package:final_boss/features/subjects/presentation/subject_providers.dart';
import 'package:final_boss/features/submissions/data/image_processor.dart';
import 'package:final_boss/features/submissions/data/submissions_repository.dart';
import 'package:final_boss/features/submissions/data/upload_queue.dart';
import 'package:final_boss/features/submissions/domain/submission.dart';
import 'package:final_boss/features/submissions/presentation/submissions_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeHomeRepo implements HomeRepository {
  @override
  Future<Result<HomeSummary>> fetchHomeSummary(String userId) async =>
      const Success(
        HomeSummary(
          nickname: 'FlashAbebe',
          avatarKey: 'lion',
          totalXp: 320,
          level: 3,
          levelStartXp: 200,
          nextLevelXp: 450,
          streak: 9,
          longestStreak: 12,
          freezes: 2,
          dailyTargetBlocks: 3,
          todayDoneBlocks: 1,
          todayBlocks: [],
        ),
      );

  @override
  Future<HomeSummary?> readCachedSummary(String userId) async => null;
}

class _InMemoryQueueStore implements UploadQueueStore {
  _InMemoryQueueStore(this.items);

  final List<QueuedSubmission> items;

  @override
  Future<List<QueuedSubmission>> loadQueue() async => List.of(items);

  @override
  Future<QueuedSubmission> enqueue({
    required ProcessedPhoto photo,
    String? subjectId,
    String? subjectName,
    String? note,
    WorkSource workSource = WorkSource.schoolWorksheet,
    String? lastError,
  }) async => throw UnimplementedError();

  @override
  Future<Uint8List?> readPhotoBytes(String queueId) async =>
      Uint8List.fromList([1, 2, 3]);

  @override
  Future<void> remove(String id) async {
    items.removeWhere((e) => e.id == id);
  }
}

class _SuccessfulSubRepo implements SubmissionsRepository {
  int uploadCount = 0;

  @override
  Future<Result<List<Submission>>> fetchMySubmissions() async =>
      const Success([]);

  @override
  Future<Result<Submission>> submitWork({
    required ProcessedPhoto photo,
    String? subjectId,
    String? blockId,
    String? note,
    WorkSource workSource = WorkSource.schoolWorksheet,
  }) async {
    uploadCount++;
    return Success(
      Submission(
        id: 'sub-$uploadCount',
        studentId: 'stu-1',
        storagePath: 'stu-1/q.jpg',
        status: SubmissionStatus.pending,
        bonusXp: 0,
        createdAt: DateTime(2026, 12, 10),
      ),
    );
  }
}

class _FakeStudentsRepo implements MentorStudentRepository {
  @override
  Future<Result<List<StudentSummary>>> fetchStudents() async => const Success([
    StudentSummary(
      id: 's1',
      displayName: 'Abebe Kebede',
      nickname: 'FlashAbebe',
      avatarKey: 'lion',
      timezone: 'Africa/Addis_Ababa',
    ),
    StudentSummary(
      id: 's2',
      displayName: 'Sara Tadesse',
      nickname: 'StarSara',
      avatarKey: 'eagle',
      timezone: 'Africa/Addis_Ababa',
    ),
  ]);

  @override
  Future<Result<StudentSummary>> createStudent(
    CreateStudentInput input,
  ) async => throw UnimplementedError();

  @override
  Future<Result<void>> resetStudentPassword({
    required String studentId,
    required String newPassword,
  }) async => const Success(null);

  @override
  Future<Result<void>> deleteStudent(String studentId) async =>
      const Success(null);
}

class _FakeSubjectsRepo implements SubjectRepository {
  @override
  Future<Result<List<Subject>>> fetchSubjects() async => const Success([
    Subject(
      id: 'sub-math',
      mentorId: 'm1',
      name: 'Math',
      colorHex: '#3B82F6',
      iconKey: 'calculate',
    ),
    Subject(
      id: 'sub-phy',
      mentorId: 'm1',
      name: 'Physics',
      colorHex: '#FFC845',
      iconKey: 'science',
    ),
  ]);

  @override
  Future<Result<Subject>> createSubject({
    required String name,
    required String colorHex,
    required String iconKey,
  }) async => throw UnimplementedError();

  @override
  Future<Result<void>> deleteSubject(String subjectId) async =>
      const Success(null);

  @override
  Future<Result<List<Subject>>> seedStarterSubjects() async =>
      const Success([]);
}

class _FakePracticeRepo implements PracticeRepository {
  @override
  Future<Result<List<PracticeQuestion>>> fetchPracticeQuestions({
    String? subjectId,
  }) async => const Success([]);

  @override
  Future<Result<QuestionAttemptOutcome>> submitAttempt({
    required String questionId,
    required int chosenIndex,
  }) async => throw UnimplementedError();

  @override
  Future<Result<List<PracticeQuestion>>> fetchMentorQuestions() async =>
      const Success([
        PracticeQuestion(
          id: 'q1',
          subjectId: 'sub-math',
          subjectName: 'Math',
          subjectColor: '#3B82F6',
          text: 'What is 7 x 8?',
          options: ['54', '56', '58', '64'],
          correctIndex: 1,
        ),
        PracticeQuestion(
          id: 'q2',
          subjectId: 'sub-phy',
          subjectName: 'Physics',
          subjectColor: '#FFC845',
          text: 'Unit of electrical resistance?',
          options: ['Ohm', 'Volt', 'Watt', 'Ampere'],
          correctIndex: 0,
        ),
      ]);

  @override
  Future<Result<PracticeQuestion>> createQuestion(
    CreateQuestionInput input,
  ) async => throw UnimplementedError();

  @override
  Future<Result<void>> deleteQuestion(String questionId) async =>
      const Success(null);
}

class _AuthedStudentRepo implements AuthRepository {
  final _ctrl = StreamController<bool>.broadcast();

  @override
  Stream<bool> get onAuthStateChanged => _ctrl.stream;

  @override
  Future<Result<UserProfile?>> loadCurrentProfile() async => const Success(
    UserProfile(
      id: 'stu-1',
      role: AppRole.student,
      displayName: 'Abebe Kebede',
      nickname: 'FlashAbebe',
      avatarKey: 'lion',
      mentorId: 'mentor-1',
      timezone: 'Africa/Addis_Ababa',
    ),
  );

  @override
  Future<Result<UserProfile>> signIn({
    required String email,
    required String password,
  }) async => throw UnimplementedError();

  @override
  Future<Result<void>> signOut() async => const Success(null);

  void dispose() => _ctrl.close();
}

void main() {
  testWidgets(
    'StudentHomeScreen shows offline queue shortcut and Retry All uploads items',
    (tester) async {
      final authRepo = _AuthedStudentRepo();
      addTearDown(authRepo.dispose);

      final queueStore = _InMemoryQueueStore([
        const QueuedSubmission(
          id: 'q-1',
          imageHash: 'hash-1',
          queuedAtIso: '2026-12-10T10:00:00Z',
        ),
      ]);
      final subRepo = _SuccessfulSubRepo();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(authRepo),
            homeRepositoryProvider.overrideWithValue(_FakeHomeRepo()),
            uploadQueueStoreProvider.overrideWithValue(queueStore),
            submissionsRepositoryProvider.overrideWithValue(subRepo),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const StudentHomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('1 photo'), findsOneWidget);
      expect(find.text(AppStrings.retryAllButton), findsOneWidget);

      await tester.tap(find.text(AppStrings.retryAllButton));
      await tester.pumpAndSettle();

      expect(subRepo.uploadCount, 1);
      expect(queueStore.items, isEmpty);
    },
  );

  testWidgets('MentorStudentsScreen filters students by name or @nickname', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          mentorStudentRepositoryProvider.overrideWithValue(
            _FakeStudentsRepo(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const MentorStudentsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Abebe Kebede'), findsOneWidget);
    expect(find.text('Sara Tadesse'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Star');
    await tester.pumpAndSettle();

    expect(find.text('Abebe Kebede'), findsNothing);
    expect(find.text('Sara Tadesse'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'nobody');
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.noSearchResultsTitle), findsOneWidget);
  });

  testWidgets('MentorQuestionsScreen filters questions by subject ChoiceChip', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          subjectRepositoryProvider.overrideWithValue(_FakeSubjectsRepo()),
          practiceRepositoryProvider.overrideWithValue(_FakePracticeRepo()),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const MentorQuestionsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('What is 7 x 8?'), findsOneWidget);
    expect(find.text('Unit of electrical resistance?'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Physics'));
    await tester.pumpAndSettle();

    expect(find.text('What is 7 x 8?'), findsNothing);
    expect(find.text('Unit of electrical resistance?'), findsOneWidget);
  });

  testWidgets('GoRouter shows fallback page on unknown route and recovers', (
    tester,
  ) async {
    final authRepo = _AuthedStudentRepo();
    addTearDown(authRepo.dispose);

    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(authRepo),
        homeRepositoryProvider.overrideWithValue(_FakeHomeRepo()),
      ],
    );
    addTearDown(container.dispose);

    final router = container.read(appRouterProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: AppTheme.darkTheme,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    router.go('/student/does-not-exist');
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.routeNotFoundTitle), findsOneWidget);
    expect(find.text(AppStrings.returnHomeButton), findsOneWidget);

    await tester.tap(find.text(AppStrings.returnHomeButton));
    await tester.pumpAndSettle();
    expect(find.text('FlashAbebe'), findsOneWidget);
  });
}
