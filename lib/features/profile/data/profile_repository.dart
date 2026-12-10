import 'dart:io';

import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/mentor/domain/student_detail_models.dart';
import 'package:final_boss/features/profile/domain/badge_item.dart';
import 'package:final_boss/features/profile/domain/quest_score.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Contract for fetching Quest Score, badges, and student XP history from Postgres.
abstract class ProfileRepository {
  Future<Result<QuestScore>> fetchQuestScore({String? studentId});

  Future<Result<List<BadgeItem>>> fetchBadges({String? studentId});

  Future<Result<List<XpHistoryEntry>>> fetchMyXpHistory({int limit = 20});
}

/// Supabase RPC implementation of [ProfileRepository].
class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Result<QuestScore>> fetchQuestScore({String? studentId}) async {
    try {
      final raw = await _client.rpc<Map<String, dynamic>>(
        'get_quest_score',
        params: {'p_student': studentId},
      );
      return Success(QuestScore.fromJson(raw));
    } catch (error) {
      if (error is SocketException) {
        return const Failure(AppStrings.networkOfflineError);
      }
      return const Failure(AppStrings.loadQuestScoreError);
    }
  }

  @override
  Future<Result<List<BadgeItem>>> fetchBadges({String? studentId}) async {
    try {
      final raw = await _client.rpc<List<dynamic>>(
        'get_badges',
        params: {'p_student': studentId},
      );
      return Success(
        raw.cast<Map<String, dynamic>>().map(BadgeItem.fromJson).toList(),
      );
    } catch (error) {
      if (error is SocketException) {
        return const Failure(AppStrings.networkOfflineError);
      }
      return const Failure(AppStrings.loadBadgesError);
    }
  }

  @override
  Future<Result<List<XpHistoryEntry>>> fetchMyXpHistory({
    int limit = 20,
  }) async {
    try {
      final raw = await _client.rpc<List<dynamic>>(
        'get_my_xp_history',
        params: {'p_limit': limit},
      );
      return Success(
        raw.cast<Map<String, dynamic>>().map(XpHistoryEntry.fromJson).toList(),
      );
    } catch (error) {
      if (error is SocketException) {
        return const Failure(AppStrings.networkOfflineError);
      }
      return const Failure(AppStrings.loadXpHistoryError);
    }
  }
}

/// Offline placeholder repository when Supabase keys are omitted.
class UnconfiguredProfileRepository implements ProfileRepository {
  const UnconfiguredProfileRepository();

  @override
  Future<Result<QuestScore>> fetchQuestScore({String? studentId}) async {
    return const Success(
      QuestScore(
        total: 0,
        effort: 0,
        readiness: 0,
        consistencyPts: 0,
        streakPts: 0,
        workPts: 0,
        readinessPct: 0,
        isLocked: false,
        tip: 'Plan and finish 2 study blocks this week to build Consistency points.',
      ),
    );
  }

  @override
  Future<Result<List<BadgeItem>>> fetchBadges({String? studentId}) async =>
      const Success([]);

  @override
  Future<Result<List<XpHistoryEntry>>> fetchMyXpHistory({
    int limit = 20,
  }) async => const Success([]);
}
