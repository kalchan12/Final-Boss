import 'dart:io';

import 'package:final_boss/core/demo/demo_store.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/supabase/client.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Snapshot of the mentor's current week prize and optional winner.
class WeeklyPrizeStatus {
  const WeeklyPrizeStatus({
    this.title,
    this.rewardAmountEtb = 0,
    this.winnerId,
    this.winnerNickname,
  });

  final String? title;
  final int rewardAmountEtb;
  final String? winnerId;
  final String? winnerNickname;

  factory WeeklyPrizeStatus.fromJson(Map<String, dynamic> json) {
    return WeeklyPrizeStatus(
      title: json['title'] as String?,
      rewardAmountEtb: (json['reward_amount_etb'] as num?)?.toInt() ?? 0,
      winnerId: json['winner_id'] as String?,
      winnerNickname: json['winner_nickname'] as String?,
    );
  }
}

/// Contract for mentor settings actions (weekly prizes, etc.).
abstract class MentorSettingsRepository {
  Future<Result<WeeklyPrizeStatus>> fetchWeeklyPrizeStatus();

  Future<Result<void>> setWeeklyPrize(
    String title, {
    int rewardAmountEtb = 0,
  });

  Future<Result<void>> awardWeeklyPrize(String winnerId);

  Future<Result<bool>> fetchDoubleXpEnabled();

  Future<Result<bool>> setDoubleXp(bool enabled);
}

class SupabaseMentorSettingsRepository implements MentorSettingsRepository {
  SupabaseMentorSettingsRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Result<WeeklyPrizeStatus>> fetchWeeklyPrizeStatus() async {
    try {
      final raw = await _client.rpc<Map<String, dynamic>>(
        'get_weekly_prize_status',
      );
      return Success(WeeklyPrizeStatus.fromJson(raw));
    } catch (error) {
      if (error is SocketException) {
        return const Failure(AppStrings.networkOfflineError);
      }
      return const Success(WeeklyPrizeStatus());
    }
  }

  @override
  Future<Result<void>> setWeeklyPrize(
    String title, {
    int rewardAmountEtb = 0,
  }) async {
    try {
      await _client.rpc<Map<String, dynamic>>(
        'set_weekly_prize',
        params: {
          'p_title': title.trim(),
          'p_reward_amount_etb': rewardAmountEtb < 0 ? 0 : rewardAmountEtb,
        },
      );
      return const Success(null);
    } catch (error) {
      if (error is SocketException) {
        return const Failure(AppStrings.networkOfflineError);
      }
      if (error is PostgrestException && error.message.isNotEmpty) {
        return Failure(error.message);
      }
      return const Failure(AppStrings.savePrizeError);
    }
  }

  @override
  Future<Result<void>> awardWeeklyPrize(String winnerId) async {
    try {
      await _client.rpc<Map<String, dynamic>>(
        'award_weekly_prize',
        params: {'p_winner_id': winnerId},
      );
      return const Success(null);
    } catch (error) {
      if (error is SocketException) {
        return const Failure(AppStrings.networkOfflineError);
      }
      if (error is PostgrestException && error.message.isNotEmpty) {
        return Failure(error.message);
      }
      return const Failure(AppStrings.savePrizeError);
    }
  }

  @override
  Future<Result<bool>> fetchDoubleXpEnabled() async {
    try {
      final raw = await _client.rpc<Map<String, dynamic>>(
        'get_double_xp_status',
      );
      return Success((raw['enabled'] as bool?) ?? false);
    } catch (error) {
      if (error is SocketException) {
        return const Failure(AppStrings.networkOfflineError);
      }
      return const Success(false);
    }
  }

  @override
  Future<Result<bool>> setDoubleXp(bool enabled) async {
    try {
      final raw = await _client.rpc<Map<String, dynamic>>(
        'set_double_xp',
        params: {'p_enabled': enabled, 'p_hours': 48},
      );
      return Success((raw['enabled'] as bool?) ?? enabled);
    } catch (error) {
      if (error is SocketException) {
        return const Failure(AppStrings.networkOfflineError);
      }
      return const Failure(AppStrings.savePrizeError);
    }
  }
}

class UnconfiguredMentorSettingsRepository implements MentorSettingsRepository {
  const UnconfiguredMentorSettingsRepository();

  @override
  Future<Result<WeeklyPrizeStatus>> fetchWeeklyPrizeStatus() async {
    final store = DemoStore.instance;
    return Success(
      WeeklyPrizeStatus(
        title: store.weeklyPrizeTitle,
        rewardAmountEtb: store.weeklyPrizeAmountEtb,
        winnerNickname: store.weeklyPrizeWinnerNickname,
      ),
    );
  }

  @override
  Future<Result<void>> setWeeklyPrize(
    String title, {
    int rewardAmountEtb = 0,
  }) async {
    DemoStore.instance.weeklyPrizeTitle = title.trim();
    DemoStore.instance.weeklyPrizeAmountEtb =
        rewardAmountEtb < 0 ? 0 : rewardAmountEtb;
    return const Success(null);
  }

  @override
  Future<Result<void>> awardWeeklyPrize(String winnerId) async {
    DemoStore.instance.awardDemoPrize(winnerId);
    return const Success(null);
  }

  @override
  Future<Result<bool>> fetchDoubleXpEnabled() async =>
      Success(DemoStore.instance.doubleXpEnabled);

  @override
  Future<Result<bool>> setDoubleXp(bool enabled) async {
    DemoStore.instance.doubleXpEnabled = enabled;
    return Success(enabled);
  }
}

final mentorSettingsRepositoryProvider = Provider<MentorSettingsRepository>((
  ref,
) {
  if (!SupabaseBootstrap.isInitialized) {
    return const UnconfiguredMentorSettingsRepository();
  }
  return SupabaseMentorSettingsRepository(Supabase.instance.client);
});
