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
import 'package:final_boss/features/mentor/presentation/mentor_review_screen.dart';
import 'package:final_boss/features/profile/data/profile_repository.dart';
import 'package:final_boss/features/profile/domain/badge_item.dart';
import 'package:final_boss/features/profile/domain/quest_score.dart';
import 'package:final_boss/features/profile/presentation/profile_providers.dart';
import 'package:final_boss/features/quests/domain/daily_quest.dart';
import 'package:final_boss/features/quests/presentation/mystery_chest_card.dart';
import 'package:final_boss/shared/widgets/quest_score_card.dart';
import 'package:final_boss/shared/widgets/rivalry_card.dart';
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

class _RichHomeRepo implements HomeRepository {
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
          daysUntilExam: 12,
          isFinalSprint: true,
          dailyTargetBlocks: 3,
          todayDoneBlocks: 1,
          doubleXpActive: true,
          chestReady: true,
          chestOpened: false,
          todayBlocks: [
            TodayStudyBlock(
              id: 'blk-1',
              title: 'Electromagnetism Notes',
              plannedDate: '2026-12-10',
              startTime: '16:00:00',
              durationMin: 45,
              subjectId: 'sub-phy',
              subjectName: 'Physics',
              subjectColorHex: '#FFC845',
              subjectIconKey: 'science',
              checkInStatus: 'pending',
            ),
          ],
          dailyQuests: [
            DailyQuest(
              id: 'q-1',
              kind: 'first_block',
              target: 1,
              progress: 1,
              xp: 15,
              completed: true,
            ),
            DailyQuest(
              id: 'q-2',
              kind: 'submit_one',
              target: 1,
              progress: 0,
              xp: 20,
              completed: false,
            ),
          ],
        ),
      );

  @override
  Future<HomeSummary?> readCachedSummary(String userId) async => null;
}

class _RichArenaRepo implements ArenaRepository {
  @override
  Future<Result<LeaderboardData>> fetchLeaderboard(
    LeaderboardPeriod period,
  ) async => Success(
    LeaderboardData(
      period: period,
      weekEnd: '2026-12-13',
      prize: const WeeklyPrize(title: 'Pizza & Study Break'),
      entries: const [
        LeaderboardEntry(
          studentId: 'stu-1',
          nickname: 'FlashAbebe',
          avatarKey: 'lion',
          xp: 120,
          totalXp: 320,
          level: 3,
          streak: 9,
          longestStreak: 12,
          verifiedWeek: 2,
          rank: 1,
          isMe: true,
        ),
        LeaderboardEntry(
          studentId: 'stu-2',
          nickname: 'StarSara',
          avatarKey: 'eagle',
          xp: 95,
          totalXp: 280,
          level: 3,
          streak: 6,
          longestStreak: 8,
          verifiedWeek: 1,
          rank: 2,
          isMe: false,
        ),
      ],
    ),
  );
}

class _RichProfileRepo implements ProfileRepository {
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
      const Success([
        BadgeItem(
          code: 'first_blood',
          title: 'First Blood',
          description: 'Complete your first study block.',
          earned: true,
        ),
        BadgeItem(
          code: 'streak_7',
          title: 'Week Warrior',
          description: '7-day study streak.',
          earned: false,
        ),
      ]);

  @override
  Future<Result<List<XpHistoryEntry>>> fetchMyXpHistory({
    int limit = 20,
  }) async => const Success([]);
}

class _TwoStudentDashboardRepo implements MentorDashboardRepository {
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
        MentorStudentOverview(
          studentId: 'stu-2',
          displayName: 'Sara Tadesse',
          nickname: 'StarSara',
          avatarKey: 'eagle',
          questScore: 68,
          streak: 6,
          freezes: 1,
          xpThisWeek: 95,
          totalXp: 280,
          level: 3,
          pendingReviews: 0,
        ),
      ]);
}

class _OneReviewRepo implements MentorReviewRepository {
  @override
  Future<Result<List<PendingReviewItem>>> fetchPendingQueue() async => Success([
    PendingReviewItem(
      id: 'sub-1',
      studentId: 'stu-1',
      studentName: 'Abebe Kebede',
      studentNickname: 'FlashAbebe',
      storagePath: 'stu-1/sample.jpg',
      createdAt: DateTime(2026, 12, 10, 14),
      subjectName: 'Physics',
      note: 'Solved Q1-Q10 cleanly.',
    ),
  ]);

  @override
  Future<Result<ReviewOutcome>> reviewSubmission({
    required String submissionId,
    required bool approve,
    int bonusXp = 0,
    String? feedback,
  }) async => Success(
    ReviewOutcome(
      id: submissionId,
      status: approve ? 'approved' : 'rejected',
      xpAwarded: approve ? 20 + bonusXp : 0,
    ),
  );
}

void main() {
  testWidgets(
    'Student Home, Arena, and Profile render side-by-side on 1024x768 landscape tablet',
    (tester) async {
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
            homeRepositoryProvider.overrideWithValue(_RichHomeRepo()),
            arenaRepositoryProvider.overrideWithValue(_RichArenaRepo()),
            profileRepositoryProvider.overrideWithValue(_RichProfileRepo()),
          ],
          child: const FinalBossApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      // Home two-column check: block on left, MysteryChestCard on right
      final blockRect = tester.getRect(find.text('Electromagnetism Notes'));
      final chestRect = tester.getRect(find.byType(MysteryChestCard));
      expect(blockRect.left, lessThan(500));
      expect(chestRect.left, greaterThan(500));
      expect(tester.takeException(), isNull);

      // Navigate to Arena -> RivalryCard on left, leaderboard rows on right
      await tester.tap(find.text(AppStrings.navArena));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      final rivalryRect = tester.getRect(find.byType(RivalryCard));
      final saraRect = tester.getRect(find.text('StarSara').last);
      expect(rivalryRect.left, lessThan(450));
      expect(saraRect.left, greaterThan(450));
      expect(tester.takeException(), isNull);

      // Navigate to Profile -> QuestScoreCard on right, ThemeSelectorCard on left
      await tester.tap(find.text(AppStrings.navProfile));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      final questRect = tester.getRect(find.byType(QuestScoreCard));
      final practiceRect = tester.getRect(
        find.text(AppStrings.practiceCardTitle),
      );
      expect(practiceRect.left, lessThan(550));
      expect(questRect.left, greaterThan(550));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Student Profile renders cleanly on 800x1280 portrait tablet', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1280);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final authRepo = _RoleAuthRepo(AppRole.student);
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          homeRepositoryProvider.overrideWithValue(_RichHomeRepo()),
          arenaRepositoryProvider.overrideWithValue(_RichArenaRepo()),
          profileRepositoryProvider.overrideWithValue(_RichProfileRepo()),
        ],
        child: const FinalBossApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    await tester.tap(find.text(AppStrings.navProfile));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byType(QuestScoreCard), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Mentor Dashboard renders 2 student columns on 1024x768 tablet', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1024, 768);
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
            _TwoStudentDashboardRepo(),
          ),
          mentorReviewRepositoryProvider.overrideWithValue(_OneReviewRepo()),
        ],
        child: const FinalBossApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    final abebeRect = tester.getRect(find.text('Abebe Kebede'));
    final saraRect = tester.getRect(find.text('Sara Tadesse'));
    expect(saraRect.left, greaterThan(abebeRect.right));
    expect((saraRect.top - abebeRect.top).abs(), lessThan(8));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Mentor Review renders photo viewer and controls side-by-side on 1024x768 tablet',
    (tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            mentorReviewRepositoryProvider.overrideWithValue(_OneReviewRepo()),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const MentorReviewScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      final viewerRect = tester.getRect(find.byType(InteractiveViewer));
      final approveRect = tester.getRect(find.text(AppStrings.approveButton));
      expect(viewerRect.left, lessThan(500));
      expect(approveRect.left, greaterThan(500));
      expect(tester.takeException(), isNull);
    },
  );
}
