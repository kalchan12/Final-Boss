import 'package:final_boss/core/theme/app_theme.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/shared/widgets/app_icon_badge.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('GameCard variants, AppIconBadge, StatusPill, and SectionHeader render cleanly', (
    tester,
  ) async {
    var tapped = false;

    for (final theme in [
      AppTheme.darkTheme,
      AppTheme.lightTheme,
      AppTheme.pinkishTheme,
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                Builder(
                  builder: (context) {
                    final p = context.palette;
                    return Column(
                      children: [
                        SectionHeader(
                          title: 'Overview',
                          icon: Icons.bolt_rounded,
                          accent: p.xpGold,
                          trailing: StatusPill(
                            label: 'ACTIVE',
                            color: p.success,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        GameCard(
                          accentColor: p.xpGold,
                          hero: true,
                          child: Row(
                            children: [
                              AppIconBadge(
                                icon: Icons.workspace_premium_rounded,
                                color: p.xpGold,
                                filled: true,
                              ),
                              const SizedBox(width: AppSpacing.md),
                              const Text('Hero HUD'),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        GameCard(
                          accentColor: p.primary,
                          accentPlacement: GameCardAccent.leftBar,
                          onTap: () => tapped = true,
                          child: const Text('Left bar interactive card'),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Overview'), findsOneWidget);
      expect(find.text('ACTIVE'), findsOneWidget);
      expect(find.text('Hero HUD'), findsOneWidget);
      expect(find.text('Left bar interactive card'), findsOneWidget);
    }

    await tester.tap(find.text('Left bar interactive card'));
    expect(tapped, isTrue);
  });
}
