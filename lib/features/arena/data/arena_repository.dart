import 'dart:io';

import 'package:final_boss/core/demo/demo_store.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/arena/domain/leaderboard_models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Contract for fetching the Arena leaderboard.
abstract class ArenaRepository {
  Future<Result<LeaderboardData>> fetchLeaderboard(LeaderboardPeriod period);
}

/// Supabase RPC implementation of [ArenaRepository].
class SupabaseArenaRepository implements ArenaRepository {
  SupabaseArenaRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Result<LeaderboardData>> fetchLeaderboard(
    LeaderboardPeriod period,
  ) async {
    try {
      final raw = await _client.rpc<Map<String, dynamic>>(
        'get_leaderboard',
        params: {'p_period': period.apiValue},
      );
      return Success(LeaderboardData.fromJson(raw));
    } catch (error) {
      if (error is SocketException) {
        return const Failure(AppStrings.networkOfflineError);
      }
      return const Failure(AppStrings.loadArenaError);
    }
  }
}

/// Offline placeholder when Supabase keys are omitted.
class UnconfiguredArenaRepository implements ArenaRepository {
  const UnconfiguredArenaRepository();

  @override
  Future<Result<LeaderboardData>> fetchLeaderboard(
    LeaderboardPeriod period,
  ) async {
    return Success(DemoStore.instance.buildLeaderboard(period));
  }
}
