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
import 'package:final_boss/features/auth/presentation/login_screen.dart';
import 'package:final_boss/features/auth/presentation/register_screen.dart';
import 'package:final_boss/features/home/data/home_repository.dart';
import 'package:final_boss/features/home/domain/home_summary.dart';
import 'package:final_boss/features/home/presentation/home_providers.dart';
import 'package:final_boss/features/mentor/domain/student_detail_models.dart';
import 'package:final_boss/features/profile/data/profile_repository.dart';
import 'package:final_boss/features/profile/domain/badge_item.dart';
import 'package:final_boss/features/profile/domain/quest_score.dart';
import 'package:final_boss/features/profile/presentation/profile_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _StudentAuthRepo implements AuthRepository {
  final _controller = StreamController<bool>.broadcast();

  @override
  Stream<bool> get onAuthStateChanged => _controller.stream;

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

  void dispose() => _controller.close();
}

class _HomeRepo implements HomeRepository {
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
          doubleXpActive: true,
          todayBlocks: [
            TodayStudyBlock(
              id: 'blk-1',
              title: 'Electromagnetism Problem Set Review',
              plannedDate: '2026-12-08',
              startTime: '16:00:00',
              durationMin: 45,
              subjectId: 'sub-phy',
              subjectName: 'Physics',
              subjectColorHex: '#FFC845',
              subjectIconKey: 'science',
              checkInStatus: 'pending',
            ),
          ],
        ),
      );

  @override
  Future<HomeSummary?> readCachedSummary(String userId) async => null;
}

class _ArenaRepo implements ArenaRepository {
  @override
  Future<Result<LeaderboardData>> fetchLeaderboard(
    LeaderboardPeriod period,
  ) async {
    return const Success(
      LeaderboardData(
        period: LeaderboardPeriod.week,
        entries: [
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
}

class _ProfileRepo implements ProfileRepository {
  @override
  Future<Result<QuestScore>> fetchQuestScore({String? studentId}) async {
    return const Success(
      QuestScore(
        total: 74,
        effort: 38,
        readiness: 36,
        consistencyPts: 16,
        streakPts: 8,
        workPts: 14,
        readinessPct: 72,
        isLocked: false,
        tip: 'Keep steady blocks this week.',
      ),
    );
  }

  @override
  Future<Result<List<BadgeItem>>> fetchBadges({String? studentId}) async {
    return const Success([
      BadgeItem(
        code: 'first_blood',
        title: 'First Blood',
        description: 'Complete your first study check-in.',
        earned: true,
      ),
    ]);
  }

  @override
  Future<Result<List<XpHistoryEntry>>> fetchMyXpHistory({
    int limit = 20,
  }) async => const Success([]);
}

void main() {
  testWidgets('LoginScreen renders cleanly on 360x640 with 1.3x font scale', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const LoginScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('RegisterScreen renders cleanly on 360x640 with 1.3x font scale', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const RegisterScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // Advance to Page 2 on 360x640 with 1.3x font scale as well.
    await tester.enterText(find.byType(TextFormField).at(0), 'Abebe Kebede');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'abebe@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(2), 'secret123');
    await tester.ensureVisible(find.text(AppStrings.continueButton));
    await tester.tap(find.text(AppStrings.continueButton));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.registerStep2Label), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Student Home, Arena, and Profile render cleanly on 360x640 with 1.3x font scale',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final authRepo = _StudentAuthRepo();
      addTearDown(authRepo.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(authRepo),
            homeRepositoryProvider.overrideWithValue(_HomeRepo()),
            arenaRepositoryProvider.overrideWithValue(_ArenaRepo()),
            profileRepositoryProvider.overrideWithValue(_ProfileRepo()),
          ],
          child: const FinalBossApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('FlashAbebe'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text(AppStrings.navArena));
      await tester.pumpAndSettle();
      expect(find.text('FlashAbebe'), findsWidgets);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text(AppStrings.navProfile));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.effortLabel), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
