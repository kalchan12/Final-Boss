import 'dart:async';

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
import 'package:final_boss/features/quests/data/quests_repository.dart';
import 'package:final_boss/features/quests/domain/daily_quest.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _SlowChestQuestsRepo implements QuestsRepository {
  int openCalls = 0;

  @override
  Future<Result<ChestReward>> openDailyChest() async {
    openCalls++;
    await Future<void>.delayed(const Duration(milliseconds: 120));
    return const Success(
      ChestReward(xpGained: 15, totalXp: 115, level: 2, levelUp: false),
    );
  }
}

class _ChestHomeRepo implements HomeRepository {
  @override
  Future<HomeSummary?> readCachedSummary(String userId) async => null;

  @override
  Future<Result<HomeSummary>> fetchHomeSummary(String userId) async =>
      const Success(
        HomeSummary(
          nickname: 'FlashAbebe',
          avatarKey: 'lion',
          totalXp: 100,
          level: 2,
          levelStartXp: 50,
          nextLevelXp: 200,
          streak: 3,
          longestStreak: 3,
          freezes: 0,
          todayBlocks: [],
          dailyQuests: [
            DailyQuest(
              id: 'dq-1',
              kind: 'first_block',
              progress: 1,
              target: 1,
              xp: 5,
              completed: true,
            ),
            DailyQuest(
              id: 'dq-2',
              kind: 'submit_one',
              progress: 1,
              target: 1,
              xp: 5,
              completed: true,
            ),
            DailyQuest(
              id: 'dq-3',
              kind: 'finish_all_blocks',
              progress: 1,
              target: 1,
              xp: 5,
              completed: true,
            ),
          ],
          chestReady: true,
          chestOpened: false,
        ),
      );
}

class _StubStudentAuthRepo implements AuthRepository {
  final _ctrl = StreamController<bool>.broadcast();

  @override
  Stream<bool> get onAuthStateChanged => _ctrl.stream;

  @override
  Future<Result<UserProfile?>> loadCurrentProfile() async => const Success(
    UserProfile(
      id: 'stu-1',
      role: AppRole.student,
      displayName: 'Abebe',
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
  testWidgets('MysteryChestCard Open button ignores double taps while loading', (
    tester,
  ) async {
    final authRepo = _StubStudentAuthRepo();
    final questsRepo = _SlowChestQuestsRepo();
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          homeRepositoryProvider.overrideWithValue(_ChestHomeRepo()),
          questsRepositoryProvider.overrideWithValue(questsRepo),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const StudentHomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -400));
    await tester.pumpAndSettle();

    final openBtn = find.text(AppStrings.chestOpenButton);
    expect(openBtn, findsOneWidget);

    await tester.tap(openBtn);
    await tester.pump(const Duration(milliseconds: 20));
    await tester.tap(openBtn, warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 700));

    expect(questsRepo.openCalls, 1);
  });
}
