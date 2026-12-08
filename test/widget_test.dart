import 'package:final_boss/app.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/streak_flame.dart';
import 'package:final_boss/shared/widgets/xp_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App boots to login placeholder and previews both shells', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: FinalBossApp()),
    );
    await tester.pumpAndSettle();

    // Launches to login placeholder
    expect(find.text(AppStrings.appName), findsOneWidget);
    expect(find.text(AppStrings.loginTitle), findsOneWidget);
    expect(find.text(AppStrings.previewStudent), findsOneWidget);
    expect(find.text(AppStrings.previewMentor), findsOneWidget);

    // Stub redirect to student shell
    await tester.tap(find.text(AppStrings.previewStudent));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.navHome), findsOneWidget);
    expect(find.text(AppStrings.navPlan), findsOneWidget);
    expect(find.text(AppStrings.navArena), findsOneWidget);
    expect(find.text(AppStrings.navProfile), findsOneWidget);
    expect(find.byType(XpBar), findsOneWidget);
    expect(find.byType(StreakFlame), findsOneWidget);
    expect(find.byType(GameCard), findsWidgets);

    // Return to login
    await tester.tap(find.byIcon(Icons.logout_rounded));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.loginTitle), findsOneWidget);

    // Stub redirect to mentor shell
    await tester.tap(find.text(AppStrings.previewMentor));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.navDashboard), findsOneWidget);
    expect(find.text(AppStrings.navReview), findsOneWidget);
    expect(find.text(AppStrings.navStudents), findsOneWidget);
  });

  testWidgets('Shared HUD widgets render XP, streak, and freeze chips', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              XpBar(level: 3, currentXp: 240, nextLevelXp: 450),
              StreakFlame(streakDays: 6, freezes: 2),
            ],
          ),
        ),
      ),
    );

    expect(find.text('LVL 3'), findsOneWidget);
    expect(find.text('240 / 450 XP'), findsOneWidget);
    expect(find.text('6'), findsOneWidget);
    expect(find.text('2 freezes'), findsOneWidget);
  });
}
