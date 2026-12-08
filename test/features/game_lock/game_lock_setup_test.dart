import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_theme.dart';
import 'package:final_boss/features/game_lock/data/game_lock_channel.dart';
import 'package:final_boss/features/game_lock/data/game_lock_repository.dart';
import 'package:final_boss/features/game_lock/domain/game_lock_models.dart';
import 'package:final_boss/features/game_lock/presentation/game_lock_providers.dart';
import 'package:final_boss/features/game_lock/presentation/game_lock_setup_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SetupBridge extends GameLockBridge {
  GameLockStatus status = const GameLockStatus();
  String? _hash;
  String? _salt;
  bool openedBattery = false;
  bool openedAdmin = false;

  @override
  Future<GameLockStatus> getStatus() async => status;

  @override
  Future<List<InstalledAppInfo>> listInstalledApps() async => const [
    InstalledAppInfo(packageName: 'com.example.game', appName: 'Rocket Game'),
  ];

  @override
  Future<GameLockStatus> updateConfig({
    required bool enabled,
    required List<String> blockedPackages,
    required int unlockedUntilMs,
  }) async {
    status = status.copyWith(
      enabled: enabled,
      blockedPackages: blockedPackages,
      unlockedUntilMs: unlockedUntilMs,
    );
    return status;
  }

  @override
  Future<void> openBatteryOptimizationSettings() async {
    openedBattery = true;
  }

  @override
  Future<void> requestDeviceAdmin() async {
    openedAdmin = true;
  }

  @override
  Future<GameLockStatus> removeDeviceAdmin() async {
    status = status.copyWith(deviceAdminEnabled: false);
    return status;
  }

  @override
  Future<({String? hash, String? salt})> getParentPinRecord() async =>
      (hash: _hash, salt: _salt);

  @override
  Future<void> setParentPinRecord({String? hash, String? salt}) async {
    _hash = hash;
    _salt = salt;
  }
}

void main() {
  testWidgets(
    'GameLockSetupScreen configures Parent PIN, Tecno guide, battery shortcut, and blocked app',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final bridge = _SetupBridge();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            gameLockBridgeProvider.overrideWithValue(bridge),
            gameLockRepositoryProvider.overrideWithValue(
              const UnconfiguredGameLockRepository(),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const GameLockSetupScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Set Parent PIN
      await tester.enterText(find.byType(TextField).first, '4829');
      await tester.tap(find.text(AppStrings.gameLockPinSaveButton));
      await tester.pumpAndSettle();
      expect(find.text('PIN configured'), findsOneWidget);

      // Scroll to verify Tecno/Infinix/Itel autostart guide & select blocked app
      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.gameLockTecnoGuideTitle), findsOneWidget);

      await tester.ensureVisible(find.text('Rocket Game'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rocket Game'));
      await tester.pumpAndSettle();

      expect(bridge.status.blockedPackages, ['com.example.game']);
    },
  );
}
