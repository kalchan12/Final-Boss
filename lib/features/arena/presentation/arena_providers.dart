import 'package:final_boss/core/supabase/client.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/arena/data/arena_repository.dart';
import 'package:final_boss/features/arena/domain/leaderboard_models.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final arenaRepositoryProvider = Provider<ArenaRepository>((ref) {
  if (!SupabaseBootstrap.isInitialized) {
    return const UnconfiguredArenaRepository();
  }
  return SupabaseArenaRepository(Supabase.instance.client);
});

class ArenaPeriodNotifier extends Notifier<LeaderboardPeriod> {
  @override
  LeaderboardPeriod build() => LeaderboardPeriod.week;

  void select(LeaderboardPeriod period) => state = period;
}

final arenaPeriodProvider =
    NotifierProvider<ArenaPeriodNotifier, LeaderboardPeriod>(
      ArenaPeriodNotifier.new,
    );

class ArenaController extends AsyncNotifier<LeaderboardData> {
  @override
  Future<LeaderboardData> build() {
    ref.watch(authControllerProvider.select((s) => s.profile?.id));
    final period = ref.watch(arenaPeriodProvider);
    return _load(period);
  }

  Future<LeaderboardData> _load(LeaderboardPeriod period) async {
    final repo = ref.read(arenaRepositoryProvider);
    final result = await repo.fetchLeaderboard(period);
    switch (result) {
      case Success(:final data):
        return data;
      case Failure(:final message):
        throw Exception(message);
    }
  }

  Future<void> refresh() async {
    final period = ref.read(arenaPeriodProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _load(period));
  }
}

final arenaLeaderboardProvider =
    AsyncNotifierProvider<ArenaController, LeaderboardData>(
      ArenaController.new,
      retry: (_, _) => null,
    );
