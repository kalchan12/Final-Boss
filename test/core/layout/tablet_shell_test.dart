import 'dart:async';

import 'package:final_boss/app.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_theme.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/arena/data/arena_repository.dart';
import 'package:final_boss/features/arena/domain/leaderboard_models.dart';
import 'package:final_boss/features/arena/presentation/arena_providers.dart';
import 'package:final_boss/features/auth/data/auth_repository.dart';
import 'package:final_boss/features/auth/domain/user_profile.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/home/data/home_repository.dart';
import 'package:final_boss/features/home/domain/home_summary.dart';
import 'package:final_boss/features/home/presentation/home_providers.dart';
import 'package:final_boss/features/mentor/data/mentor_dashboard_repository.dart';
import 'package:final_boss/features/mentor/data/mentor_review_repository.dart';
import 'package:final_boss/features/mentor/domain/mentor_overview_models.dart';
import 'package:final_boss/features/mentor/domain/review_models.dart';
import 'package:final_boss/features/mentor/domain/student_detail_models.dart';
import 'package:final_boss/features/mentor/presentation/mentor_dashboard_providers.dart';
import 'package:final_boss/features/mentor/presentation/mentor_review_providers.dart';
import 'package:final_boss/features/profile/data/profile_repository.dart';
import 'package:final_boss/features/profile/domain/badge_item.dart';
import 'package:final_boss/features/profile/domain/quest_score.dart';
import 'package:final_boss/features/profile/presentation/profile_providers.dart';
import 'package:final_boss/shared/widgets/responsive_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _RoleAuthRepo implements AuthRepository {
  _RoleAuthRepo(this.role);

  final AppRole role;
  final _controller = StreamController<bool>.broadcast();

  @override
  Stream<bool> get onAuthStateChanged => _controller.stream;

  @override
  Future<Result<UserProfile?>> loadCurrentProfile() async => Success(
    UserProfile(
      id: role == AppRole.mentor ? 'mentor-1' : 'stu-1',
      role: role,
      displayName: role == AppRole.mentor ? 'Coach Dawit' : 'Abebe Kebede',
      nickname: role == AppRole.mentor ? 'Dawit' : 'FlashAbebe',
      avatarKey: 'lion',
      mentorId: role == AppRole.mentor ? null : 'mentor-1',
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

  void dispose() => _controller.close();
}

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
          daysUntilExam: 18,
          isFinalSprint: true,
          dailyTargetBlocks: 3,
          todayDoneBlocks: 1,
          doubleXpActive: false,
          todayBlocks: [],
        ),
      );

  @override
  Future<HomeSummary?> readCachedSummary(String userId) async => null;
}

class _FakeArenaRepo implements ArenaRepository {
  @override
  Future<Result<LeaderboardData>> fetchLeaderboard(
    LeaderboardPeriod period,
  ) async => Success(LeaderboardData(period: period, entries: const []));
}

class _FakeProfileRepo implements ProfileRepository {
  @override
  Future<Result<QuestScore>> fetchQuestScore({String? studentId}) async =>
      const Success(
        QuestScore(
          total: 74,
          effort: 38,
          readiness: 36,
          consistencyPts: 16,
          streakPts: 8,
          workPts: 14,
          readinessPct: 72,
          isLocked: false,
          tip: 'Steady work.',
        ),
      );

  @override
  Future<Result<List<BadgeItem>>> fetchBadges({String? studentId}) async =>
      const Success([]);

  @override
  Future<Result<List<XpHistoryEntry>>> fetchMyXpHistory({
    int limit = 20,
  }) async => const Success([]);
}

class _FakeMentorDashboardRepo implements MentorDashboardRepository {
  @override
  Future<Result<List<MentorStudentOverview>>> fetchOverview() async =>
      const Success([
        MentorStudentOverview(
          studentId: 'stu-1',
          displayName: 'Abebe Kebede',
          nickname: 'FlashAbebe',
          avatarKey: 'lion',
          questScore: 74,
          streak: 9,
          freezes: 2,
          xpThisWeek: 120,
          totalXp: 320,
          level: 3,
          pendingReviews: 1,
        ),
      ]);
}

class _FakeMentorReviewRepo implements MentorReviewRepository {
  @override
  Future<Result<List<PendingReviewItem>>> fetchPendingQueue() async =>
      const Success([]);

  @override
  Future<Result<ReviewOutcome>> reviewSubmission({
    required String submissionId,
    required bool approve,
    int bonusXp = 0,
    String? feedback,
  }) async => throw UnimplementedError();
}

void main() {
  testWidgets(
    'AdaptiveNavShell uses NavigationBar on 390x844 phone and NavigationRail on 800x1280 tablet',
    (tester) async {
      var selected = 0;
      const destinations = [
        AdaptiveDestination(
          label: 'Home',
          icon: Icons.home_outlined,
          selectedIcon: Icons.home_rounded,
        ),
        AdaptiveDestination(
          label: 'Plan',
          icon: Icons.calendar_today_outlined,
          selectedIcon: Icons.calendar_today_rounded,
        ),
      ];

      Widget buildHarness(int current) => MaterialApp(
        theme: AppTheme.darkTheme,
        home: StatefulBuilder(
          builder: (context, setState) {
            return AdaptiveNavShell(
              selectedIndex: current,
              onDestinationSelected: (idx) {
                setState(() => current = idx);
                selected = idx;
              },
              destinations: destinations,
              body: ResponsiveCenter(child: Text('Tab $current')),
            );
          },
        ),
      );

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildHarness(selected));
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);

      tester.view.physicalSize = const Size(800, 1280);
      await tester.pumpWidget(buildHarness(selected));
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      await tester.tap(find.text('Plan'));
      await tester.pump();
      expect(selected, 1);
      expect(find.text('Tab 1'), findsOneWidget);
    },
  );

  testWidgets('Student shell shows NavigationRail on 1024x768 tablet', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authRepo = _RoleAuthRepo(AppRole.student);
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          homeRepositoryProvider.overrideWithValue(_FakeHomeRepo()),
          arenaRepositoryProvider.overrideWithValue(_FakeArenaRepo()),
          profileRepositoryProvider.overrideWithValue(_FakeProfileRepo()),
        ],
        child: const FinalBossApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text(AppStrings.navHome), findsOneWidget);
    expect(find.text(AppStrings.navArena), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Mentor shell shows NavigationRail on 800x1280 tablet', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1280);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authRepo = _RoleAuthRepo(AppRole.mentor);
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          mentorDashboardRepositoryProvider.overrideWithValue(
            _FakeMentorDashboardRepo(),
          ),
          mentorReviewRepositoryProvider.overrideWithValue(
            _FakeMentorReviewRepo(),
          ),
        ],
        child: const FinalBossApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text(AppStrings.navDashboard), findsOneWidget);
    expect(find.text(AppStrings.navReview), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
