import 'package:final_boss/features/game_lock/domain/game_lock_models.dart';
import 'package:flutter/services.dart';

/// MethodChannel bridge to Android [AppBlockerAccessibilityService] and config store.
class GameLockBridge {
  GameLockBridge({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(channelName);

  static const String channelName = 'com.finalboss.app/game_lock';

  final MethodChannel _channel;
  VoidCallback? _onTriggeredListener;

  void attachTriggerListener(VoidCallback onTriggered) {
    _onTriggeredListener = onTriggered;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onGameLockTriggered') {
        _onTriggeredListener?.call();
      }
    });
  }

  void detachTriggerListener() {
    _onTriggeredListener = null;
    _channel.setMethodCallHandler(null);
  }

  Future<GameLockStatus> getStatus() async {
    try {
      final raw = await _channel.invokeMapMethod<Object?, Object?>('getStatus');
      if (raw == null) return const GameLockStatus();
      return GameLockStatus.fromMap(raw);
    } on MissingPluginException {
      return const GameLockStatus();
    } on PlatformException {
      return const GameLockStatus();
    }
  }

  Future<GameLockStatus> updateConfig({
    required bool enabled,
    required List<String> blockedPackages,
    required int unlockedUntilMs,
  }) async {
    try {
      final raw = await _channel.invokeMapMethod<Object?, Object?>(
        'updateConfig',
        {
          'enabled': enabled,
          'blockedPackages': blockedPackages,
          'unlockedUntilMs': unlockedUntilMs,
        },
      );
      if (raw == null) {
        return GameLockStatus(
          enabled: enabled,
          blockedPackages: blockedPackages,
          unlockedUntilMs: unlockedUntilMs,
        );
      }
      return GameLockStatus.fromMap(raw);
    } on MissingPluginException {
      return GameLockStatus(
        enabled: enabled,
        blockedPackages: blockedPackages,
        unlockedUntilMs: unlockedUntilMs,
      );
    } on PlatformException {
      return GameLockStatus(
        enabled: enabled,
        blockedPackages: blockedPackages,
        unlockedUntilMs: unlockedUntilMs,
      );
    }
  }

  Future<void> clearLaunchRequest() async {
    try {
      await _channel.invokeMethod<void>('clearLaunchRequest');
    } on MissingPluginException {
      // No-op in non-Android test environments.
    }
  }

  Future<void> openAccessibilitySettings() async {
    try {
      await _channel.invokeMethod<void>('openAccessibilitySettings');
    } on MissingPluginException {
      // No-op in non-Android test environments.
    }
  }

  Future<void> requestDeviceAdmin() async {
    try {
      await _channel.invokeMethod<void>('requestDeviceAdmin');
    } on MissingPluginException {
      // No-op in non-Android test environments.
    }
  }

  Future<GameLockStatus> removeDeviceAdmin() async {
    try {
      final raw = await _channel.invokeMapMethod<Object?, Object?>(
        'removeDeviceAdmin',
      );
      if (raw == null) return const GameLockStatus();
      return GameLockStatus.fromMap(raw);
    } on MissingPluginException {
      return const GameLockStatus();
    } on PlatformException {
      return const GameLockStatus();
    }
  }

  Future<void> openBatteryOptimizationSettings() async {
    try {
      await _channel.invokeMethod<void>('openBatteryOptimizationSettings');
    } on MissingPluginException {
      // No-op in non-Android test environments.
    }
  }

  Future<({String? hash, String? salt})> getParentPinRecord() async {
    try {
      final raw = await _channel.invokeMapMethod<Object?, Object?>(
        'getParentPinRecord',
      );
      return (
        hash: raw?['hash'] as String?,
        salt: raw?['salt'] as String?,
      );
    } on MissingPluginException {
      return (hash: null, salt: null);
    } on PlatformException {
      return (hash: null, salt: null);
    }
  }

  Future<void> setParentPinRecord({String? hash, String? salt}) async {
    try {
      await _channel.invokeMethod<void>('setParentPinRecord', {
        'hash': hash,
        'salt': salt,
      });
    } on MissingPluginException {
      // No-op in non-Android test environments.
    }
  }

  Future<List<InstalledAppInfo>> listInstalledApps() async {
    try {
      final raw = await _channel.invokeListMethod<Object?>('listInstalledApps');
      if (raw == null) return const [];
      return raw
          .whereType<Map<Object?, Object?>>()
          .map(InstalledAppInfo.fromMap)
          .where((a) => a.packageName.isNotEmpty)
          .toList();
    } on MissingPluginException {
      return const [];
    } on PlatformException {
      return const [];
    }
  }
}
