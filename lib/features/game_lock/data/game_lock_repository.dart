import 'dart:io';

import 'package:final_boss/core/demo/demo_store.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Remote snapshot of `public.game_lock_settings` per SECURITY.md section 9:
/// blocked packages, enabled flag, unlocked_until, and blocked event count only.
class GameLockRemoteSettings {
  const GameLockRemoteSettings({
    required this.studentId,
    required this.enabled,
    required this.blockedPackages,
    required this.blockedEventCount,
    this.unlockedUntilMs = 0,
  });

  final String studentId;
  final bool enabled;
  final List<String> blockedPackages;
  final int blockedEventCount;
  final int unlockedUntilMs;

  factory GameLockRemoteSettings.fromJson(Map<String, dynamic> json) {
    final rawPkgs = json['blocked_packages'] as List<dynamic>? ?? const [];
    final rawUntil = json['unlocked_until'] as String?;
    final parsedUntil = rawUntil != null ? DateTime.tryParse(rawUntil) : null;
    return GameLockRemoteSettings(
      studentId: json['student_id'] as String? ?? '',
      enabled: json['enabled'] as bool? ?? false,
      blockedPackages: rawPkgs.map((e) => e.toString()).toList(),
      blockedEventCount: (json['blocked_event_count'] as num?)?.toInt() ?? 0,
      unlockedUntilMs: parsedUntil?.millisecondsSinceEpoch ?? 0,
    );
  }
}

abstract class GameLockRepository {
  Future<Result<GameLockRemoteSettings>> fetchSettings({String? studentId});

  Future<Result<GameLockRemoteSettings>> syncStudentSettings({
    required bool enabled,
    required List<String> blockedPackages,
    required int blockedEventCount,
    int? unlockedUntilMs,
  });

  Future<Result<String>> issueFallbackCode(String studentId);

  Future<Result<bool>> verifyFallbackCode(String code);
}

class UnconfiguredGameLockRepository implements GameLockRepository {
  const UnconfiguredGameLockRepository();

  @override
  Future<Result<GameLockRemoteSettings>> fetchSettings({
    String? studentId,
  }) async =>
      Success(DemoStore.instance.buildGameLockSettings(studentId: studentId));

  @override
  Future<Result<GameLockRemoteSettings>> syncStudentSettings({
    required bool enabled,
    required List<String> blockedPackages,
    required int blockedEventCount,
    int? unlockedUntilMs,
  }) async {
    final store = DemoStore.instance;
    store.lockEnabled = enabled;
    store.blockedPackages = List.of(blockedPackages);
    store.blockedEventCount = blockedEventCount;
    return Success(store.buildGameLockSettings());
  }

  @override
  Future<Result<String>> issueFallbackCode(String studentId) async =>
      const Success('BOSS24');

  @override
  Future<Result<bool>> verifyFallbackCode(String code) async =>
      Success(code.trim().toUpperCase() == 'BOSS24');
}

class SupabaseGameLockRepository implements GameLockRepository {
  SupabaseGameLockRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Result<GameLockRemoteSettings>> fetchSettings({
    String? studentId,
  }) async {
    try {
      final raw = await _client.rpc(
        'get_game_lock_settings',
        params: {'p_student_id': studentId},
      );
      return Success(
        GameLockRemoteSettings.fromJson(raw as Map<String, dynamic>),
      );
    } catch (e) {
      return Failure(_mapError(e, AppStrings.authGenericError));
    }
  }

  @override
  Future<Result<GameLockRemoteSettings>> syncStudentSettings({
    required bool enabled,
    required List<String> blockedPackages,
    required int blockedEventCount,
    int? unlockedUntilMs,
  }) async {
    try {
      final isoUnlock = unlockedUntilMs != null && unlockedUntilMs > 0
          ? DateTime.fromMillisecondsSinceEpoch(
              unlockedUntilMs,
              isUtc: true,
            ).toIso8601String()
          : null;
      final raw = await _client.rpc(
        'sync_game_lock_settings',
        params: {
          'p_enabled': enabled,
          'p_blocked_packages': blockedPackages,
          'p_blocked_event_count': blockedEventCount,
          'p_unlocked_until': isoUnlock,
        },
      );
      return Success(
        GameLockRemoteSettings.fromJson(raw as Map<String, dynamic>),
      );
    } catch (e) {
      return Failure(_mapError(e, AppStrings.authGenericError));
    }
  }

  @override
  Future<Result<String>> issueFallbackCode(String studentId) async {
    try {
      final raw = await _client.rpc(
        'issue_game_lock_fallback_code',
        params: {'p_student_id': studentId},
      );
      return Success(raw.toString());
    } catch (e) {
      return Failure(_mapError(e, AppStrings.authGenericError));
    }
  }

  @override
  Future<Result<bool>> verifyFallbackCode(String code) async {
    try {
      final raw = await _client.rpc(
        'verify_game_lock_fallback_code',
        params: {'p_code': code},
      );
      return Success(raw == true);
    } catch (e) {
      return Failure(_mapError(e, AppStrings.gameLockFallbackInvalid));
    }
  }

  String _mapError(Object error, String fallback) {
    if (error is SocketException) {
      return AppStrings.networkOfflineError;
    }
    if (error is PostgrestException && error.message.isNotEmpty) {
      return error.message;
    }
    return fallback;
  }
}
