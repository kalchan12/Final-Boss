import 'dart:async';

import 'package:final_boss/app.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/data/auth_repository.dart';
import 'package:final_boss/features/auth/domain/user_profile.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/home/data/home_repository.dart';
import 'package:final_boss/features/home/domain/home_summary.dart';
import 'package:final_boss/features/home/presentation/home_providers.dart';
import 'package:final_boss/features/quests/data/quests_repository.dart';
import 'package:final_boss/features/quests/domain/daily_quest.dart';
import 'package:final_boss/features/quests/presentation/mystery_chest_card.dart';
import 'package:final_boss/shared/widgets/quest_tile.dart';
import 'package:final_boss/shared/widgets/reward_popup.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeStudentAuth implements AuthRepository {
  final _c = StreamController<bool>.broadcast();
  @override
  Stream<bool> get onAuthStateChanged => _c.stream;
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
  void dispose() => _c.close();
}

class _FakeHomeRepo implements HomeRepository {
  _FakeHomeRepo(this.summary);
  HomeSummary summary;

  @override
  Future<HomeSummary?> readCachedSummary(String userId) async => null;

  @override
  Future<Result<HomeSummary>> fetchHomeSummary(String userId) async =>
      Success(summary);
}

class _FakeQuestsRepo implements QuestsRepository {
  bool opened = false;

  @override
  Future<Result<ChestReward>> openDailyChest() async {
    opened = true;
    return const Success(
      ChestReward(xpGained: 18, totalXp: 258, level: 3, levelUp: false),
    );
  }
}

void main() {
  testWidgets(
    'Home displays 3 QuestTiles and opens MysteryChest when ready',
    (tester) async {
      final auth = _FakeStudentAuth();
      addTearDown(auth.dispose);
      final questsRepo = _FakeQuestsRepo();

      final summary = HomeSummary(
        nickname: 'FlashAbebe',
        avatarKey: 'lion',
        totalXp: 240,
        level: 3,
        levelStartXp: 200,
        nextLevelXp: 450,
        streak: 6,
        longestStreak: 6,
        freezes: 1,
        todayBlocks: const [],
        dailyQuests: const [
          DailyQuest(
            id: 'q1',
            kind: 'first_block',
            target: 1,
            progress: 1,
            xp: 10,
            completed: true,
          ),
          DailyQuest(
            id: 'q2',
            kind: 'submit_one',
            target: 1,
            progress: 1,
            xp: 10,
            completed: true,
          ),
          DailyQuest(
            id: 'q3',
            kind: 'finish_all_blocks',
            target: 1,
            progress: 1,
            xp: 15,
            completed: true,
            planTomorrowMode: true,
          ),
        ],
        chestReady: true,
        chestOpened: false,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(auth),
            homeRepositoryProvider.overrideWithValue(_FakeHomeRepo(summary)),
            questsRepositoryProvider.overrideWithValue(questsRepo),
          ],
          child: const FinalBossApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();

      expect(find.byType(QuestTile), findsNWidgets(3));
      expect(find.text(AppStrings.questPlanTomorrowTitle), findsOneWidget);
      expect(find.byType(MysteryChestCard), findsOneWidget);

      await tester.tap(find.text(AppStrings.chestOpenButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      expect(questsRepo.opened, isTrue);
      expect(find.byType(RewardPopup), findsOneWidget);
      expect(find.text('+18 XP'), findsOneWidget);
    },
  );
}
