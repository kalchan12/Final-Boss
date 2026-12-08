import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/game_lock/data/game_lock_channel.dart';
import 'package:final_boss/features/game_lock/data/game_lock_repository.dart';
import 'package:final_boss/features/game_lock/domain/daily_lock_question.dart';
import 'package:final_boss/features/game_lock/domain/game_lock_models.dart';
import 'package:final_boss/features/game_lock/presentation/game_lock_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _SyncBridge extends GameLockBridge {
  _SyncBridge(this.status);

  GameLockStatus status;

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
  Future<void> clearLaunchRequest() async {
    status = status.copyWith(launchRequested: false);
  }
}

class _SyncRepo implements GameLockRepository {
  _SyncRepo({required this.remote});

  GameLockRemoteSettings remote;
  int? lastSyncedUnlockMs;
  bool syncCalled = false;

  @override
  Future<Result<GameLockRemoteSettings>> fetchSettings({
    String? studentId,
  }) async => Success(remote);

  @override
  Future<Result<GameLockRemoteSettings>> syncStudentSettings({
    required bool enabled,
    required List<String> blockedPackages,
    required int blockedEventCount,
    int? unlockedUntilMs,
  }) async {
    syncCalled = true;
    lastSyncedUnlockMs = unlockedUntilMs;
    remote = GameLockRemoteSettings(
      studentId: remote.studentId,
      enabled: enabled,
      blockedPackages: blockedPackages,
      blockedEventCount: blockedEventCount,
      unlockedUntilMs: unlockedUntilMs ?? remote.unlockedUntilMs,
    );
    return Success(remote);
  }

  @override
  Future<Result<String>> issueFallbackCode(String studentId) async =>
      const Success('A1B2C3');

  @override
  Future<Result<bool>> verifyFallbackCode(String code) async =>
      Success(code.trim().toUpperCase() == 'A1B2C3');
}

void main() {
  test('syncWithRemote applies valid server unlock and expires past midnight unlock', () async {
    final futureTodayMs = endOfTodayEpochMs(DateTime.now());
    final bridge = _SyncBridge(
      const GameLockStatus(
        enabled: true,
        blockedPackages: ['com.example.game'],
        unlockedUntilMs: 1000, // expired yesterday
        blockedCount: 4,
      ),
    );
    final repo = _SyncRepo(
      remote: GameLockRemoteSettings(
        studentId: 'stu-1',
        enabled: true,
        blockedPackages: ['com.example.game'],
        blockedEventCount: 4,
        unlockedUntilMs: futureTodayMs,
      ),
    );

    final container = ProviderContainer(
      overrides: [
        gameLockBridgeProvider.overrideWithValue(bridge),
        gameLockRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);

    await container.read(gameLockProvider.notifier).syncWithRemote();
    expect(repo.syncCalled, isTrue);
    expect(bridge.status.unlockedUntilMs, futureTodayMs);
    expect(container.read(gameLockProvider).status.unlockedUntilMs, futureTodayMs);
  });

  test('Answering daily question syncs midnight unlock to Supabase repository', () async {
    final bridge = _SyncBridge(
      const GameLockStatus(
        enabled: true,
        blockedPackages: ['com.example.game'],
        unlockedUntilMs: 0,
      ),
    );
    final repo = _SyncRepo(
      remote: const GameLockRemoteSettings(
        studentId: 'stu-1',
        enabled: true,
        blockedPackages: ['com.example.game'],
        blockedEventCount: 0,
      ),
    );

    final container = ProviderContainer(
      overrides: [
        gameLockBridgeProvider.overrideWithValue(bridge),
        gameLockRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);

    final question = BuiltInLockQuestions.forDate(DateTime.now());
    final ok = await container
        .read(gameLockProvider.notifier)
        .submitAnswer(question.fallbackCorrectIndex!);

    expect(ok, isTrue);
    expect(repo.lastSyncedUnlockMs, isNotNull);
    expect(
      repo.lastSyncedUnlockMs!,
      greaterThan(DateTime.now().millisecondsSinceEpoch),
    );
  });
}
