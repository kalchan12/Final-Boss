import 'dart:math' as math;

import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_theme.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/core/theme/theme_provider.dart';
import 'package:final_boss/features/arena/presentation/arena_screen.dart';
import 'package:final_boss/features/plan/presentation/plan_screen.dart';
import 'package:final_boss/shared/widgets/theme_selector_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

double _contrastRatio(Color fg, Color bg) {
  final l1 = fg.computeLuminance();
  final l2 = bg.computeLuminance();
  final bright = math.max(l1, l2);
  final dark = math.min(l1, l2);
  return (bright + 0.05) / (dark + 0.05);
}

void main() {
  test('All 3 theme presets meet 4.5:1 text contrast and DESIGN.md tokens', () {
    expect(AppTextStyles.fontFamily, 'Nunito');
    expect(AppRadius.card, 12);
    expect(AppRadius.button, 12);
    expect(AppRadius.chip, 999);

    for (final preset in AppThemePreset.values) {
      final p = AppPalette.ofPreset(preset);
      expect(
        _contrastRatio(p.textHigh, p.bg),
        greaterThanOrEqualTo(4.5),
        reason: '${preset.name}: textHigh on bg',
      );
      expect(
        _contrastRatio(p.textHigh, p.surface),
        greaterThanOrEqualTo(4.5),
        reason: '${preset.name}: textHigh on surface',
      );
      expect(
        _contrastRatio(p.textMid, p.surface),
        greaterThanOrEqualTo(4.5),
        reason: '${preset.name}: textMid on surface',
      );
      expect(
        _contrastRatio(p.onPrimary, p.primary),
        greaterThanOrEqualTo(4.5),
        reason: '${preset.name}: onPrimary on primary',
      );
      expect(
        _contrastRatio(p.onXpGold, p.xpGold),
        greaterThanOrEqualTo(4.5),
        reason: '${preset.name}: onXpGold on xpGold',
      );
    }
  });

  testWidgets('ThemeSelectorCard switches between Navy Dark, Light, and Pinkish and persists', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      ProviderScope(
        child: Consumer(
          builder: (context, ref, _) {
            final preset = ref.watch(themePresetProvider);
            return MaterialApp(
              theme: AppTheme.forPreset(preset),
              home: const Scaffold(
                body: Center(child: ThemeSelectorCard()),
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Default is Navy Dark
    Scaffold scaffold = tester.widget(find.byType(Scaffold));
    expect(scaffold.backgroundColor, isNull);
    expect(
      Theme.of(tester.element(find.byType(ThemeSelectorCard))).scaffoldBackgroundColor,
      AppPalette.navyDark.bg,
    );

    // Switch to Pinkish
    await tester.tap(find.text(AppStrings.themePinkishLabel));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(ThemeSelectorCard))).scaffoldBackgroundColor,
      AppPalette.pinkish.bg,
    );

    // Switch to Light
    await tester.tap(find.text(AppStrings.themeLightLabel));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(ThemeSelectorCard))).scaffoldBackgroundColor,
      AppPalette.light.bg,
    );

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('app_theme_preset_v1'), AppThemePreset.light.storageKey);
  });

  testWidgets('PlanScreen and ArenaScreen use active Light and Pinkish palettes', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    for (final preset in [AppThemePreset.light, AppThemePreset.pinkish]) {
      final expected = AppPalette.ofPreset(preset);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.forPreset(preset),
            home: const PlanScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final fab = tester.widget<FloatingActionButton>(
        find.byType(FloatingActionButton),
      );
      expect(fab.backgroundColor, expected.primary);
      expect(fab.foregroundColor, expected.onPrimary);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.forPreset(preset),
            home: const ArenaScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ArenaScreen), findsOneWidget);
    }
  });
}
