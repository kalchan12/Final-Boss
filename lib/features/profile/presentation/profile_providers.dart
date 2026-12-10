import 'package:final_boss/core/supabase/client.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/mentor/domain/student_detail_models.dart';
import 'package:final_boss/features/profile/data/profile_repository.dart';
import 'package:final_boss/features/profile/domain/badge_item.dart';
import 'package:final_boss/features/profile/domain/quest_score.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  if (!SupabaseBootstrap.isInitialized) {
    return const UnconfiguredProfileRepository();
  }
  return SupabaseProfileRepository(Supabase.instance.client);
});

class QuestScoreController extends AsyncNotifier<QuestScore> {
  @override
  Future<QuestScore> build() {
    ref.watch(authControllerProvider.select((s) => s.profile?.id));
    return _load();
  }

  Future<QuestScore> _load() async {
    final repo = ref.read(profileRepositoryProvider);
    final result = await repo.fetchQuestScore();
    switch (result) {
      case Success(:final data):
        return data;
      case Failure(:final message):
        throw Exception(message);
    }
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_load);
  }
}

final questScoreProvider =
    AsyncNotifierProvider<QuestScoreController, QuestScore>(
      QuestScoreController.new,
      retry: (_, _) => null,
    );

final studentBadgesProvider = FutureProvider<List<BadgeItem>>((ref) async {
  ref.watch(authControllerProvider.select((s) => s.profile?.id));
  final repo = ref.read(profileRepositoryProvider);
  final result = await repo.fetchBadges();
  switch (result) {
    case Success(:final data):
      return data;
    case Failure(:final message):
      throw Exception(message);
  }
}, retry: (_, _) => null);

final myXpHistoryProvider = FutureProvider<List<XpHistoryEntry>>((ref) async {
  ref.watch(authControllerProvider.select((s) => s.profile?.id));
  final repo = ref.read(profileRepositoryProvider);
  final result = await repo.fetchMyXpHistory();
  switch (result) {
    case Success(:final data):
      return data;
    case Failure(:final message):
      throw Exception(message);
  }
}, retry: (_, _) => null);
