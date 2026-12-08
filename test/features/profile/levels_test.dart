import 'package:final_boss/core/theme/app_theme.dart';
import 'package:final_boss/features/checkin/domain/checkin_models.dart';
import 'package:final_boss/features/profile/domain/level_titles.dart';
import 'package:final_boss/shared/widgets/reward_popup.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('LevelTitles maps all level bands from GAMIFICATION.md', () {
    expect(LevelTitles.titleForLevel(1), 'Rookie');
    expect(LevelTitles.titleForLevel(2), 'Apprentice');
    expect(LevelTitles.titleForLevel(3), 'Apprentice');
    expect(LevelTitles.titleForLevel(4), 'Scholar');
    expect(LevelTitles.titleForLevel(5), 'Scholar');
    expect(LevelTitles.titleForLevel(6), 'Strategist');
    expect(LevelTitles.titleForLevel(8), 'Strategist');
    expect(LevelTitles.titleForLevel(9), 'Master');
    expect(LevelTitles.titleForLevel(11), 'Master');
    expect(LevelTitles.titleForLevel(12), 'Legend');
    expect(LevelTitles.titleForLevel(20), 'Legend');
  });

  testWidgets('RewardPopup shows Level Up rank title celebration', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: const Scaffold(
          body: RewardPopup(
            summary: CheckInCompletionSummary(
              xpGained: 30,
              blockXp: 15,
              streakXp: 15,
              totalXp: 460,
              level: 4,
              levelUp: true,
              streak: 7,
              freezes: 1,
              freezeEarned: false,
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 700));

    expect(find.text('Rank: Scholar'), findsOneWidget);
    expect(find.text('+30 XP'), findsOneWidget);
  });
}
