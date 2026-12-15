import 'package:final_boss/app.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/shared/widgets/streak_flame.dart';
import 'package:final_boss/shared/widgets/xp_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App boots to login screen when unconfigured', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: FinalBossApp()),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.appName), findsOneWidget);
    expect(find.text(AppStrings.loginTitle), findsOneWidget);
    expect(find.text(AppStrings.loginButton), findsOneWidget);
    expect(find.text(AppStrings.registerButton), findsOneWidget);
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
