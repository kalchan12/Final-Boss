import 'dart:convert';
import 'dart:io';

import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/home/domain/home_summary.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Contract for loading and caching the student Home HUD summary.
abstract class HomeRepository {
  Future<HomeSummary?> readCachedSummary(String userId);

  Future<Result<HomeSummary>> fetchHomeSummary(String userId);
}

/// Supabase RPC + SharedPreferences cache-first repository.
class SupabaseHomeRepository implements HomeRepository {
  SupabaseHomeRepository(this._client);

  final SupabaseClient _client;

  static String _cacheKey(String userId) => 'home_summary_v1_$userId';

  @override
  Future<HomeSummary?> readCachedSummary(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey(userId));
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return HomeSummary.fromJson(decoded);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Result<HomeSummary>> fetchHomeSummary(String userId) async {
    try {
      final raw = await _client.rpc<Map<String, dynamic>>('get_home_summary');
      final summary = HomeSummary.fromJson(raw);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey(userId), jsonEncode(summary.toJson()));

      return Success(summary);
    } catch (error) {
      if (error is SocketException) {
        return const Failure(AppStrings.networkOfflineError);
      }
      return const Failure(AppStrings.loadHomeError);
    }
  }
}

/// Placeholder repository used when Supabase keys are omitted.
class UnconfiguredHomeRepository implements HomeRepository {
  const UnconfiguredHomeRepository();

  @override
  Future<HomeSummary?> readCachedSummary(String userId) async => null;

  @override
  Future<Result<HomeSummary>> fetchHomeSummary(String userId) async {
    return const Success(
      HomeSummary(
        nickname: 'Player',
        avatarKey: 'default',
        totalXp: 0,
        level: 1,
        levelStartXp: 0,
        nextLevelXp: 50,
        streak: 0,
        longestStreak: 0,
        freezes: 0,
        daysUntilExam: 50,
        todayBlocks: [],
      ),
    );
  }
}
