import 'dart:async';

import 'package:final_boss/core/demo/demo_store.dart';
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
import 'package:final_boss/features/mentor/data/mentor_student_repository.dart';
import 'package:final_boss/features/mentor/data/mock_test_repository.dart';
import 'package:final_boss/features/mentor/data/student_detail_repository.dart';
import 'package:final_boss/features/mentor/domain/mentor_student_models.dart';
import 'package:final_boss/features/mentor/domain/mock_test_models.dart';
import 'package:final_boss/features/mentor/domain/student_detail_models.dart';
import 'package:final_boss/features/mentor/presentation/mentor_student_detail_screen.dart';
import 'package:final_boss/features/mentor/presentation/mentor_student_providers.dart';
import 'package:final_boss/features/mentor/presentation/mock_test_providers.dart';
import 'package:final_boss/features/plan/data/plan_repository.dart';
import 'package:final_boss/features/plan/domain/study_block.dart';
import 'package:final_boss/features/plan/presentation/plan_providers.dart';
import 'package:final_boss/features/profile/data/profile_repository.dart';
import 'package:final_boss/features/profile/domain/badge_item.dart';
import 'package:final_boss/features/profile/domain/quest_score.dart';
import 'package:final_boss/features/profile/presentation/profile_providers.dart';
import 'package:final_boss/shared/widgets/xp_history_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuthRepo implements AuthRepository {
  _FakeAuthRepo(this.profile);
  final UserProfile profile;
  final _ctrl = StreamController<bool>.broadcast();

  @override
  Stream<bool> get onAuthStateChanged => _ctrl.stream;

  @override
  Future<Result<UserProfile?>> loadCurrentProfile() async => Success(profile);

  @override
  Future<Result<UserProfile>> signIn({
    required String email,
    required String password,
  }) async => Success(profile);

  @override
  Future<Result<void>> signOut() async => const Success(null);

  void dispose() => _ctrl.close();
}

class _FakeHomeRepo implements HomeRepository {
  int fetchCalls = 0;

  @override
  Future<HomeSummary?> readCachedSummary(String userId) async => null;

  @override
  Future<Result<HomeSummary>> fetchHomeSummary(String userId) async {
    fetchCalls++;
    return const Success(
      HomeSummary(
        nickname: 'FlashAbebe',
        avatarKey: 'lion',
        totalXp: 200,
        level: 3,
        levelStartXp: 200,
        nextLevelXp: 450,
        streak: 4,
        longestStreak: 4,
        freezes: 0,
        todayBlocks: [],
      ),
    );
  }
}

class _FakePlanRepo extends UnconfiguredPlanRepository {
  @override
  Future<Result<List<StudyBlock>>> fetchWeekBlocks(DateTime weekMonday) async =>
      const Success([]);

  @override
  Future<Result<List<StudyBlock>>> createBlock(StudyBlockDraft draft) async =>
      Success([
        StudyBlock(
          id: 'blk-new',
          studentId: 'stu-1',
          subjectId: draft.subjectId,
          title: draft.title,
          plannedDate: '2026-12-10',
          startTime: draft.startTime,
          durationMin: draft.durationMin,
          createdBy: 'stu-1',
        ),
      ]);
}

class _FakeStudentsRepo implements MentorStudentRepository {
  String? resetStudentId;
  String? resetPasswordValue;
  String? deletedStudentId;

  @override
  Future<Result<List<StudentSummary>>> fetchStudents() async => const Success([
    StudentSummary(
      id: 'stu-1',
      displayName: 'Abebe Kebede',
      nickname: 'FlashAbebe',
      avatarKey: 'lion',
      timezone: 'Africa/Addis_Ababa',
    ),
  ]);

  @override
  Future<Result<StudentSummary>> createStudent(CreateStudentInput input) async =>
      throw UnimplementedError();

  @override
  Future<Result<void>> resetStudentPassword({
    required String studentId,
    required String newPassword,
  }) async {
    resetStudentId = studentId;
    resetPasswordValue = newPassword;
    return const Success(null);
  }

  @override
  Future<Result<void>> deleteStudent(String studentId) async {
    deletedStudentId = studentId;
    return const Success(null);
  }
}

class _FakeProfileRepo implements ProfileRepository {
  @override
  Future<Result<List<BadgeItem>>> fetchBadges({String? studentId}) async =>
      const Success([]);

  @override
  Future<Result<List<XpHistoryEntry>>> fetchMyXpHistory({
    int limit = 20,
  }) async => const Success([]);

  @override
  Future<Result<QuestScore>> fetchQuestScore({String? studentId}) async =>
      const Success(
        QuestScore(
          total: 75,
          effort: 38,
          readiness: 37,
          consistencyPts: 16,
          streakPts: 8,
          workPts: 14,
          readinessPct: 74,
          isLocked: false,
          tip: 'Keep going!',
        ),
      );
}

class _FakeMockRepo implements MockTestRepository {
  @override
  Future<Result<MockTestOutcome>> addMockTest(AddMockTestInput input) async =>
      throw UnimplementedError();

  @override
  Future<Result<List<MockTest>>> fetchMockTests(String studentId) async =>
      const Success([]);
}

class _FakeDetailRepo implements StudentDetailRepository {
  int? savedWeeklyTarget;
  double? savedFinalExamScore;

  @override
  Future<Result<StudentDetailData>> fetchDetail(String studentId) async =>
      const Success(
        StudentDetailData(
          adherence14d: [],
          xpHistory: [],
          upcomingBlocks: [],
          settings: StudentDetailSettings(
            examDate: '2027-01-27',
            weeklySubmissionTarget: 3,
            baselineReadiness: 65,
          ),
        ),
      );

  @override
  Future<Result<void>> updateSettings({
    required String studentId,
    String? examDate,
    required int weeklySubmissionTarget,
    required double baselineReadiness,
    double? finalExamScore,
  }) async {
    savedWeeklyTarget = weeklySubmissionTarget;
    savedFinalExamScore = finalExamScore;
    return const Success(null);
  }
}

void main() {
  test('DemoStore.levelForXp and XpHistoryCard.formatReason match GAMIFICATION.md', () {
    expect(DemoStore.levelForXp(0), 1);
    expect(DemoStore.levelForXp(49), 1);
    expect(DemoStore.levelForXp(50), 2);
    expect(DemoStore.levelForXp(199), 2);
    expect(DemoStore.levelForXp(200), 3);
    expect(DemoStore.levelForXp(450), 4);
    expect(DemoStore.levelForXp(800), 5);
    expect(DemoStore.levelForXp(4050), 10);

    expect(DemoStore.startXpForLevel(1), 0);
    expect(DemoStore.startXpForLevel(2), 50);
    expect(DemoStore.startXpForLevel(3), 200);
    expect(DemoStore.startXpForLevel(5), 800);

    expect(XpHistoryCard.formatReason('checkin'), 'Study check-in');
    expect(XpHistoryCard.formatReason('streak_daily'), 'Daily streak bonus');
    expect(XpHistoryCard.formatReason('submission'), 'Worksheet approved');
    expect(
      XpHistoryCard.formatReason('Study check-in: Math'),
      'Study check-in: Math',
    );
  });

  test('PlanWeekController refreshes HomeController when student creates a block', () async {
    final auth = _FakeAuthRepo(
      const UserProfile(
        id: 'stu-1',
        role: AppRole.student,
        displayName: 'Abebe',
        nickname: 'FlashAbebe',
        avatarKey: 'lion',
        mentorId: 'mentor-1',
        timezone: 'Africa/Addis_Ababa',
      ),
    );
    final homeRepo = _FakeHomeRepo();
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        homeRepositoryProvider.overrideWithValue(homeRepo),
        planRepositoryProvider.overrideWithValue(_FakePlanRepo()),
      ],
    );
    addTearDown(() {
      auth.dispose();
      container.dispose();
    });

    container.read(authControllerProvider);
    await Future<void>.delayed(Duration.zero);
    container.read(homeControllerProvider);
    await Future<void>.delayed(Duration.zero);
    final initialFetches = homeRepo.fetchCalls;

    await container
        .read(planWeekProvider.notifier)
        .createBlock(
          StudyBlockDraft(
            title: 'Physics Review',
            plannedDate: DateTime(2026, 12, 10),
            startTime: '16:00:00',
            durationMin: 45,
          ),
        );
    await Future<void>.delayed(Duration.zero);

    expect(homeRepo.fetchCalls, greaterThan(initialFetches));
  });

  testWidgets('Mentor can tap student card in Students tab to open detail, adjust weekly target, reset password, and delete student', (
    tester,
  ) async {
    final auth = _FakeAuthRepo(
      const UserProfile(
        id: 'mentor-1',
        role: AppRole.mentor,
        displayName: 'Kal',
        nickname: 'CoachKal',
        avatarKey: 'shield',
        mentorId: null,
        timezone: 'Africa/Addis_Ababa',
      ),
    );
    final studentsRepo = _FakeStudentsRepo();
    final detailRepo = _FakeDetailRepo();
    addTearDown(auth.dispose);

    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        mentorStudentRepositoryProvider.overrideWithValue(studentsRepo),
        profileRepositoryProvider.overrideWithValue(_FakeProfileRepo()),
        mockTestRepositoryProvider.overrideWithValue(_FakeMockRepo()),
        studentDetailRepositoryProvider.overrideWithValue(detailRepo),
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

    // Go to Students tab and tap Abebe Kebede
    await tester.tap(find.text(AppStrings.navStudents));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abebe Kebede'));
    await tester.pumpAndSettle();

    expect(find.byType(MentorStudentDetailScreen), findsOneWidget);

    // Adjust weekly target from 3 -> 4 and save
    final detailScroll = find
        .descendant(
          of: find.byType(MentorStudentDetailScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    final incFinder = find.byIcon(Icons.add_circle_outline_rounded);
    await tester.scrollUntilVisible(incFinder, 200, scrollable: detailScroll);
    await tester.ensureVisible(incFinder);
    await tester.pumpAndSettle();
    await tester.tap(incFinder);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(AppStrings.saveSettingsButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.saveSettingsButton));
    await tester.pumpAndSettle();
    expect(detailRepo.savedWeeklyTarget, 4);

    // Reset student password
    final resetFinder = find.text(AppStrings.resetPasswordButton);
    await tester.scrollUntilVisible(resetFinder, 200, scrollable: detailScroll);
    await tester.ensureVisible(resetFinder);
    await tester.pumpAndSettle();
    await tester.tap(resetFinder);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextFormField),
      ),
      'newpass123',
    );
    await tester.tap(find.text(AppStrings.confirmButton));
    await tester.pumpAndSettle();
    expect(studentsRepo.resetStudentId, 'stu-1');
    expect(studentsRepo.resetPasswordValue, 'newpass123');

    // Delete student account
    final deleteFinder = find.text(AppStrings.deleteStudentButton);
    await tester.scrollUntilVisible(deleteFinder, 200, scrollable: detailScroll);
    await tester.ensureVisible(deleteFinder);
    await tester.pumpAndSettle();
    await tester.tap(deleteFinder);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.deleteButton));
    await tester.pumpAndSettle();
    expect(studentsRepo.deletedStudentId, 'stu-1');
  });
}
