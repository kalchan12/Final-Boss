import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_theme.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/arena/data/arena_repository.dart';
import 'package:final_boss/features/arena/domain/leaderboard_models.dart';
import 'package:final_boss/features/arena/presentation/arena_providers.dart';
import 'package:final_boss/features/arena/presentation/arena_screen.dart';
import 'package:final_boss/shared/widgets/rivalry_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeArenaRepository implements ArenaRepository {
  @override
  Future<Result<LeaderboardData>> fetchLeaderboard(
    LeaderboardPeriod period,
  ) async {
    if (period == LeaderboardPeriod.week) {
      return const Success(
        LeaderboardData(
          period: LeaderboardPeriod.week,
          entries: [
            LeaderboardEntry(
              studentId: 'stu-2',
              nickname: 'AceSara',
              avatarKey: 'default',
              xp: 120,
              totalXp: 520,
              level: 4,
              streak: 7,
              longestStreak: 7,
              verifiedWeek: 2,
              rank: 1,
              isMe: false,
            ),
            LeaderboardEntry(
              studentId: 'stu-1',
              nickname: 'FlashAbebe',
              avatarKey: 'lion',
              xp: 85,
              totalXp: 400,
              level: 3,
              streak: 5,
              longestStreak: 6,
              verifiedWeek: 1,
              rank: 2,
              isMe: true,
            ),
          ],
        ),
      );
    }

    return const Success(
      LeaderboardData(
        period: LeaderboardPeriod.all,
        entries: [
          LeaderboardEntry(
            studentId: 'stu-2',
            nickname: 'AceSara',
            avatarKey: 'default',
            xp: 520,
            totalXp: 520,
            level: 4,
            streak: 7,
            longestStreak: 7,
            verifiedWeek: 2,
            rank: 1,
            isMe: false,
          ),
          LeaderboardEntry(
            studentId: 'stu-1',
            nickname: 'FlashAbebe',
            avatarKey: 'lion',
            xp: 400,
            totalXp: 400,
            level: 3,
            streak: 5,
            longestStreak: 6,
            verifiedWeek: 1,
            rank: 2,
            isMe: true,
          ),
        ],
      ),
    );
  }
}

void main() {
  testWidgets('Arena shows RivalryCard, catch-up hint, and switches periods', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          arenaRepositoryProvider.overrideWithValue(_FakeArenaRepository()),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const ArenaScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(RivalryCard), findsOneWidget);
    expect(
      find.text(
        'You are 35 XP behind AceSara. 4 blocks would take the lead.',
      ),
      findsOneWidget,
    );
    expect(find.text('120 XP'), findsWidgets);

    // Switch to All time
    await tester.tap(find.text(AppStrings.arenaAllTime));
    await tester.pumpAndSettle();

    expect(find.text('520 XP'), findsWidgets);
    expect(
      find.text(
        'You are 120 XP behind AceSara. 12 blocks would take the lead.',
      ),
      findsOneWidget,
    );
  });
}
