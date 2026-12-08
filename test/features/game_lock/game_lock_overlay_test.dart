import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_theme.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/game_lock/data/game_lock_channel.dart';
import 'package:final_boss/features/game_lock/domain/daily_lock_question.dart';
import 'package:final_boss/features/game_lock/domain/game_lock_models.dart';
import 'package:final_boss/features/game_lock/presentation/game_lock_overlay_screen.dart';
import 'package:final_boss/features/game_lock/presentation/game_lock_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeGameLockBridge extends GameLockBridge {
  GameLockStatus current = const GameLockStatus(
    enabled: true,
    accessibilityEnabled: true,
    blockedPackages: ['com.example.game'],
    launchRequested: true,
    lastBlockedPackage: 'com.example.game',
  );

  int? lastUpdatedUnlockedUntilMs;

  @override
  Future<GameLockStatus> getStatus() async => current;

  @override
  Future<GameLockStatus> updateConfig({
    required bool enabled,
    required List<String> blockedPackages,
    required int unlockedUntilMs,
  }) async {
    lastUpdatedUnlockedUntilMs = unlockedUntilMs;
    current = current.copyWith(
      enabled: enabled,
      blockedPackages: blockedPackages,
      unlockedUntilMs: unlockedUntilMs,
    );
    return current;
  }

  @override
  Future<void> clearLaunchRequest() async {
    current = current.copyWith(launchRequested: false);
  }
}

void main() {
  testWidgets(
    'GameLockOverlayScreen rejects wrong answer and unlocks on right answer',
    (tester) async {
      final bridge = _FakeGameLockBridge();
      final expectedToday = BuiltInLockQuestions.forDate(DateTime.now());
      final correctIdx = expectedToday.fallbackCorrectIndex!;
      final wrongIdx = (correctIdx + 1) % expectedToday.options.length;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [gameLockBridgeProvider.overrideWithValue(bridge)],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const GameLockOverlayScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(expectedToday.text), findsOneWidget);

      // Tap wrong answer first
      final wrongLetter = String.fromCharCode(65 + wrongIdx);
      await tester.tap(
        find.text('$wrongLetter. ${expectedToday.options[wrongIdx]}'),
      );
      await tester.pumpAndSettle();

      expect(bridge.lastUpdatedUnlockedUntilMs, isNull);
      expect(find.textContaining(AppStrings.gameLockWrongAnswer), findsOneWidget);

      // Now tap right answer
      final correctLetter = String.fromCharCode(65 + correctIdx);
      await tester.tap(
        find.text('$correctLetter. ${expectedToday.options[correctIdx]}'),
      );
      await tester.pumpAndSettle();

      expect(
        bridge.lastUpdatedUnlockedUntilMs,
        greaterThan(DateTime.now().millisecondsSinceEpoch),
      );
      expect(find.text(AppStrings.gameLockUnlockedBanner), findsOneWidget);
    },
  );

  testWidgets('GameLockOverlayScreen unlocks via valid mentor fallback code', (
    tester,
  ) async {
    final bridge = _FakeGameLockBridge();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          gameLockBridgeProvider.overrideWithValue(bridge),
          gameLockFallbackVerifierProvider.overrideWithValue(
            (code) async => Success(code == 'BOSS24'),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const GameLockOverlayScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text(AppStrings.gameLockFallbackPrompt));
    await tester.tap(find.text(AppStrings.gameLockFallbackPrompt));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'BOSS24');
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(AppStrings.gameLockFallbackSubmit));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.gameLockFallbackSubmit));
    await tester.pumpAndSettle();

    expect(bridge.lastUpdatedUnlockedUntilMs, isNotNull);
    expect(find.text(AppStrings.gameLockUnlockedBanner), findsOneWidget);
  });
}
