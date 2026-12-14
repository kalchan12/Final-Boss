import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_theme.dart';
import 'package:final_boss/features/arena/domain/leaderboard_models.dart';
import 'package:final_boss/features/home/domain/home_summary.dart';
import 'package:final_boss/features/home/presentation/featured_home_carousel.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const sampleSummary = HomeSummary(
    nickname: 'FlashAbebe',
    avatarKey: 'lion',
    totalXp: 320,
    level: 3,
    levelStartXp: 200,
    nextLevelXp: 450,
    streak: 9,
    longestStreak: 12,
    freezes: 2,
    daysUntilExam: 20,
    todayDoneBlocks: 1,
    dailyTargetBlocks: 3,
    todayBlocks: [],
    weeklyPrize: WeeklyPrize(
      title: 'Weekly Cash Prize',
      rewardAmountEtb: 200,
      weekEnd: '2026-12-20',
    ),
  );

  testWidgets(
    'FeaturedHomeCarousel supports left/right swipe, auto-swipe timer, and tap callbacks',
    (tester) async {
      var arenaTapped = false;
      var planTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: FeaturedHomeCarousel(
                summary: sampleSummary,
                autoPlayInterval: const Duration(seconds: 3),
                onArenaTap: () => arenaTapped = true,
                onPlanTap: () => planTapped = true,
                onPracticeTap: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Starts on Weekly Cash Pot slide.
      expect(find.text('200 Birr'), findsOneWidget);
      await tester.tap(find.text(AppStrings.weeklyWinnerTakesLabel));
      expect(arenaTapped, isTrue);

      // Auto-advances after interval elapses.
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('Plan Your Study Blocks'), findsOneWidget);

      await tester.tap(find.text('Plan Your Study Blocks'));
      expect(planTapped, isTrue);

      // Manual swipe left advances to Practice & Quests slide.
      await tester.fling(find.byType(PageView), const Offset(-350, 0), 800);
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.practiceCardTitle), findsOneWidget);

      // Manual swipe right returns cleanly.
      await tester.fling(find.byType(PageView), const Offset(350, 0), 800);
      await tester.pumpAndSettle();
      expect(find.text('Plan Your Study Blocks'), findsOneWidget);
    },
  );

  testWidgets('GameCardStyle variants render without errors across themes', (
    tester,
  ) async {
    for (final theme in [
      AppTheme.darkTheme,
      AppTheme.lightTheme,
      AppTheme.pinkishTheme,
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: const Scaffold(
            body: Column(
              children: [
                GameCard(style: GameCardStyle.standard, child: Text('Standard')),
                GameCard(style: GameCardStyle.action, child: Text('Action')),
                GameCard(
                  style: GameCardStyle.spotlight,
                  accentColor: Colors.amber,
                  child: Text('Spotlight'),
                ),
                GameCard(style: GameCardStyle.tonal, child: Text('Tonal')),
              ],
            ),
          ),
        ),
      );
      expect(find.text('Spotlight'), findsOneWidget);
      expect(find.text('Tonal'), findsOneWidget);
    }
  });
}
