import 'dart:async';

import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_theme.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/arena/domain/leaderboard_models.dart';
import 'package:final_boss/features/auth/data/auth_repository.dart';
import 'package:final_boss/features/auth/domain/user_profile.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/home/domain/home_summary.dart';
import 'package:final_boss/features/mentor/data/mentor_settings_repository.dart';
import 'package:final_boss/features/mentor/data/mentor_student_repository.dart';
import 'package:final_boss/features/mentor/presentation/mentor_settings_screen.dart';
import 'package:final_boss/features/mentor/presentation/mentor_student_providers.dart';
import 'package:final_boss/shared/widgets/weekly_prize_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _DelayedVerifyCachedAuthRepo
    implements AuthRepository, CachedAuthProfileReader {
  _DelayedVerifyCachedAuthRepo(this.cached);

  final UserProfile cached;
  final Completer<Result<UserProfile?>> networkCompleter =
      Completer<Result<UserProfile?>>();

  @override
  Stream<bool> get onAuthStateChanged => const Stream<bool>.empty();

  @override
  Future<UserProfile?> readCachedProfile() async => cached;

  @override
  Future<Result<UserProfile?>> loadCurrentProfile() => networkCompleter.future;

  @override
  Future<Result<UserProfile>> signIn({
    required String email,
    required String password,
  }) async => throw UnimplementedError();

  @override
  Future<Result<void>> signOut() async => const Success(null);
}

class _FakeMentorSettingsRepo implements MentorSettingsRepository {
  String? savedTitle;
  int? savedAmount;

  @override
  Future<Result<WeeklyPrizeStatus>> fetchWeeklyPrizeStatus() async =>
      const Success(
        WeeklyPrizeStatus(
          title: 'Weekly Cash Prize',
          rewardAmountEtb: 200,
        ),
      );

  @override
  Future<Result<void>> setWeeklyPrize(
    String title, {
    int rewardAmountEtb = 0,
  }) async {
    savedTitle = title;
    savedAmount = rewardAmountEtb;
    return const Success(null);
  }

  @override
  Future<Result<void>> awardWeeklyPrize(String winnerId) async =>
      const Success(null);

  @override
  Future<Result<bool>> fetchDoubleXpEnabled() async => const Success(false);

  @override
  Future<Result<bool>> setDoubleXp(bool enabled) async => Success(enabled);
}

void main() {
  test('WeeklyPrize and HomeSummary serialize reward_amount_etb cleanly', () {
    final prize = WeeklyPrize.fromJson(const {
      'title': 'Weekly Cash Prize',
      'reward_amount_etb': 300,
      'week_end': '2026-12-20',
    });
    expect(prize.hasMoney, isTrue);
    expect(prize.formattedMoney, '300 Birr');

    final home = HomeSummary.fromJson(const {
      'nickname': 'FlashAbebe',
      'weekly_prize': {
        'title': 'Weekly Cash Prize',
        'reward_amount_etb': 250,
        'week_end': '2026-12-20',
      },
    });
    expect(home.weeklyPrize?.rewardAmountEtb, 250);
    expect(home.toJson()['weekly_prize']['reward_amount_etb'], 250);
  });

  testWidgets('WeeklyPrizeCard shows cash amount and winner status', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: const Scaffold(
          body: Column(
            children: [
              WeeklyPrizeCard(
                prize: WeeklyPrize(
                  title: 'Weekly Cash Prize',
                  rewardAmountEtb: 200,
                  weekEnd: '2026-12-20',
                ),
              ),
              WeeklyPrizeCard(
                prize: WeeklyPrize(
                  title: 'Weekly Cash Prize',
                  rewardAmountEtb: 200,
                  winnerNickname: 'FlashAbebe',
                ),
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('200 Birr'), findsNWidgets(2));
    expect(find.text(AppStrings.weeklyWinnerTakesLabel), findsOneWidget);
    expect(find.text('Weekly Winner: @FlashAbebe'), findsOneWidget);
  });

  testWidgets('MentorSettingsScreen saves cash reward amount in Birr', (
    tester,
  ) async {
    final settingsRepo = _FakeMentorSettingsRepo();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          mentorSettingsRepositoryProvider.overrideWithValue(settingsRepo),
          mentorStudentRepositoryProvider.overrideWithValue(
            const UnconfiguredMentorStudentRepository(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const MentorSettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('500 Birr'));
    await tester.pump();
    await tester.tap(find.text(AppStrings.savePrizeButton));
    await tester.pumpAndSettle();

    expect(settingsRepo.savedTitle, 'Weekly Cash Prize');
    expect(settingsRepo.savedAmount, 500);
  });

  testWidgets(
    'AuthController unlocks immediately from cached profile without waiting for network',
    (tester) async {
      SharedPreferences.setMockInitialValues({});

      const cached = UserProfile(
        id: 'stu-fast',
        role: AppRole.student,
        displayName: 'Abebe Kebede',
        nickname: 'FlashAbebe',
        avatarKey: 'lion',
        mentorId: 'mentor-1',
        timezone: 'Africa/Addis_Ababa',
      );
      final repo = _DelayedVerifyCachedAuthRepo(cached);
      final container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final initial = container.read(authControllerProvider);
      expect(initial.isBootstrapping, isTrue);

      await tester.pump();
      await tester.pump();

      final afterCache = container.read(authControllerProvider);
      expect(afterCache.isBootstrapping, isFalse);
      expect(afterCache.profile?.id, 'stu-fast');

      repo.networkCompleter.complete(const Success(cached));
      await tester.pump();
    },
  );
}
