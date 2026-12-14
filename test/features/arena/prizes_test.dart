import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_theme.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/arena/data/arena_repository.dart';
import 'package:final_boss/features/arena/domain/leaderboard_models.dart';
import 'package:final_boss/features/arena/presentation/arena_providers.dart';
import 'package:final_boss/features/arena/presentation/arena_screen.dart';
import 'package:final_boss/features/mentor/data/mentor_settings_repository.dart';
import 'package:final_boss/features/mentor/data/mentor_student_repository.dart';
import 'package:final_boss/features/mentor/domain/mentor_student_models.dart';
import 'package:final_boss/features/mentor/presentation/mentor_settings_screen.dart';
import 'package:final_boss/features/mentor/presentation/mentor_student_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _PrizeArenaRepo implements ArenaRepository {
  @override
  Future<Result<LeaderboardData>> fetchLeaderboard(
    LeaderboardPeriod period,
  ) async {
    return const Success(
      LeaderboardData(
        period: LeaderboardPeriod.week,
        weekEnd: '2026-12-13',
        prize: WeeklyPrize(
          title: 'Bookstore Voucher',
          winnerNickname: 'AceSara',
        ),
        entries: [],
      ),
    );
  }
}

class _ActivePrizeArenaRepo implements ArenaRepository {
  @override
  Future<Result<LeaderboardData>> fetchLeaderboard(
    LeaderboardPeriod period,
  ) async {
    return const Success(
      LeaderboardData(
        period: LeaderboardPeriod.week,
        weekEnd: '2026-12-13',
        prize: WeeklyPrize(title: 'Bookstore Voucher'),
        entries: [
          LeaderboardEntry(
            studentId: 'stu-1',
            nickname: 'FlashAbebe',
            avatarKey: 'default',
            xp: 50,
            totalXp: 50,
            level: 2,
            streak: 3,
            longestStreak: 3,
            verifiedWeek: 1,
            rank: 1,
            isMe: true,
          ),
        ],
      ),
    );
  }
}

class _FakeSettingsRepo implements MentorSettingsRepository {
  String? savedPrize;
  String? awardedWinnerId;
  bool doubleXp = false;

  @override
  Future<Result<WeeklyPrizeStatus>> fetchWeeklyPrizeStatus() async =>
      Success(WeeklyPrizeStatus(title: savedPrize));

  @override
  Future<Result<void>> awardWeeklyPrize(String winnerId) async {
    awardedWinnerId = winnerId;
    return const Success(null);
  }

  @override
  Future<Result<void>> setWeeklyPrize(
    String title, {
    int rewardAmountEtb = 0,
  }) async {
    savedPrize = title;
    return const Success(null);
  }

  @override
  Future<Result<bool>> fetchDoubleXpEnabled() async => Success(doubleXp);

  @override
  Future<Result<bool>> setDoubleXp(bool enabled) async {
    doubleXp = enabled;
    return Success(doubleXp);
  }
}

class _FakeStudentsRepo implements MentorStudentRepository {
  @override
  Future<Result<StudentSummary>> createStudent(CreateStudentInput input) async {
    throw UnimplementedError();
  }

  @override
  Future<Result<List<StudentSummary>>> fetchStudents() async => const Success([
    StudentSummary(
      id: 'stu-2',
      displayName: 'Sara T.',
      nickname: 'AceSara',
      avatarKey: 'default',
      timezone: 'Africa/Addis_Ababa',
    ),
  ]);

  @override
  Future<Result<void>> resetStudentPassword({
    required String studentId,
    required String newPassword,
  }) async => const Success(null);

  @override
  Future<Result<void>> deleteStudent(String studentId) async =>
      const Success(null);
}

void main() {
  test('WeeklyPrize parses from LeaderboardData JSON', () {
    final data = LeaderboardData.fromJson(const {
      'period': 'week',
      'week_end': '2026-12-13',
      'prize': {
        'title': 'Movie Ticket',
        'winner_nickname': 'AceSara',
      },
      'entries': <dynamic>[],
    });
    expect(data.prize?.title, 'Movie Ticket');
    expect(data.prize?.winnerNickname, 'AceSara');
    expect(_PrizeArenaRepo(), isNotNull);
  });

  testWidgets('Arena shows active weekly prize banner', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          arenaRepositoryProvider.overrideWithValue(_ActivePrizeArenaRepo()),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const ArenaScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('${AppStrings.winnerBannerPrefix} Bookstore Voucher'),
      findsOneWidget,
    );
  });

  testWidgets('MentorSettingsScreen saves prize and announces winner', (
    tester,
  ) async {
    final settingsRepo = _FakeSettingsRepo();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          mentorSettingsRepositoryProvider.overrideWithValue(settingsRepo),
          mentorStudentRepositoryProvider.overrideWithValue(
            _FakeStudentsRepo(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const MentorSettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, AppStrings.prizeTitleLabel),
      'Physics Guidebook',
    );
    await tester.tap(find.text(AppStrings.savePrizeButton));
    await tester.pumpAndSettle();
    expect(settingsRepo.savedPrize, 'Physics Guidebook');

    await tester.tap(find.text('Sara T. (@AceSara)'));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.confirmWinnerTitle), findsOneWidget);
    await tester.tap(find.text(AppStrings.confirmButton));
    await tester.pumpAndSettle();
    expect(settingsRepo.awardedWinnerId, 'stu-2');

    // Toggle Double-XP window
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(settingsRepo.doubleXp, isTrue);
  });
}
