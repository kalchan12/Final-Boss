import 'package:final_boss/features/game_lock/data/game_lock_channel.dart';
import 'package:final_boss/features/game_lock/data/game_lock_repository.dart';
import 'package:final_boss/features/game_lock/data/parent_pin_store.dart';
import 'package:final_boss/features/game_lock/domain/game_lock_models.dart';
import 'package:final_boss/features/game_lock/presentation/game_lock_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _AdminTestBridge extends GameLockBridge {
  GameLockStatus status = const GameLockStatus(
    enabled: true,
    accessibilityEnabled: true,
    deviceAdminEnabled: true,
    blockedPackages: ['com.example.game'],
    blockedCount: 2,
  );
  String? _hash;
  String? _salt;
  bool removedAdmin = false;

  @override
  Future<GameLockStatus> getStatus() async => status;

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
  Future<GameLockStatus> removeDeviceAdmin() async {
    removedAdmin = true;
    status = status.copyWith(deviceAdminEnabled: false);
    return status;
  }

  @override
  Future<void> clearLaunchRequest() async {
    status = status.copyWith(launchRequested: false);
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
  test('ParentPinStore validates format, hashes with salt, and verifies PIN', () async {
    SharedPreferences.setMockInitialValues({});
    final bridge = _AdminTestBridge();
    final store = ParentPinStore(bridge: bridge);

    expect(await store.hasPin(), isFalse);
    expect(await store.setPin('12'), isFalse); // too short
    expect(await store.setPin('abcd'), isFalse); // non-digit
    expect(await store.setPin('4829'), isTrue);
    expect(await store.hasPin(), isTrue);

    // Stored hash must never equal the plaintext PIN
    final rec = await bridge.getParentPinRecord();
    expect(rec.hash, isNotNull);
    expect(rec.hash, isNot('4829'));
    expect(rec.salt, isNotNull);

    expect(await store.verifyPin('4829'), isTrue);
    expect(await store.verifyPin('9999'), isFalse);
  });

  test('disableBlockerWithPin rejects bad PIN and disables blocker + admin on valid PIN', () async {
    SharedPreferences.setMockInitialValues({});
    final bridge = _AdminTestBridge();
    final container = ProviderContainer(
      overrides: [
        gameLockBridgeProvider.overrideWithValue(bridge),
        gameLockRepositoryProvider.overrideWithValue(
          const UnconfiguredGameLockRepository(),
        ),
      ],
    );
    addTearDown(container.dispose);

    await container.read(parentPinStoreProvider).setPin('2468');

    final wrongResult = await container
        .read(gameLockProvider.notifier)
        .disableBlockerWithPin('0000');
    expect(wrongResult, isFalse);
    expect(bridge.status.enabled, isTrue);
    expect(bridge.removedAdmin, isFalse);

    final okResult = await container
        .read(gameLockProvider.notifier)
        .disableBlockerWithPin('2468');
    expect(okResult, isTrue);
    expect(bridge.status.enabled, isFalse);
    expect(bridge.removedAdmin, isTrue);
    expect(bridge.status.deviceAdminEnabled, isFalse);
  });
}
