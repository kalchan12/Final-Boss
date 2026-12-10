import 'dart:io';

import 'package:final_boss/core/demo/demo_store.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/supabase/client.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/quests/domain/daily_quest.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Contract for opening the daily mystery chest via Postgres RPC.
abstract class QuestsRepository {
  Future<Result<ChestReward>> openDailyChest();
}

/// Supabase RPC implementation of [QuestsRepository].
class SupabaseQuestsRepository implements QuestsRepository {
  SupabaseQuestsRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Result<ChestReward>> openDailyChest() async {
    try {
      final raw = await _client.rpc<Map<String, dynamic>>('open_daily_chest');
      return Success(ChestReward.fromJson(raw));
    } catch (error) {
      if (error is SocketException) {
        return const Failure(AppStrings.networkOfflineError);
      }
      if (error is PostgrestException && error.message.isNotEmpty) {
        return Failure(error.message);
      }
      return const Failure(AppStrings.openChestError);
    }
  }
}

/// Offline placeholder when Supabase keys are omitted.
class UnconfiguredQuestsRepository implements QuestsRepository {
  const UnconfiguredQuestsRepository();

  @override
  Future<Result<ChestReward>> openDailyChest() async {
    return Success(DemoStore.instance.openDemoChest());
  }
}

final questsRepositoryProvider = Provider<QuestsRepository>((ref) {
  if (!SupabaseBootstrap.isInitialized) {
    return const UnconfiguredQuestsRepository();
  }
  return SupabaseQuestsRepository(Supabase.instance.client);
});
