import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/arena/data/arena_repository.dart';
import 'package:final_boss/features/arena/domain/leaderboard_models.dart';
import 'package:final_boss/features/arena/presentation/arena_providers.dart';
import 'package:final_boss/features/auth/data/auth_repository.dart';
import 'package:final_boss/features/plan/data/plan_repository.dart';
import 'package:final_boss/features/plan/domain/study_block.dart';
import 'package:final_boss/features/plan/presentation/plan_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FailingPlanRepo extends UnconfiguredPlanRepository {
  @override
  Future<Result<List<StudyBlock>>> fetchWeekBlocks(DateTime weekStart) async =>
      const Failure('Network down');
}

class _FailingArenaRepo implements ArenaRepository {
  @override
  Future<Result<LeaderboardData>> fetchLeaderboard(
    LeaderboardPeriod period,
  ) async => const Failure('Network down');
}

void main() {
  test(
    'clearUserSessionPrefs deletes cached user data but keeps theme, sound, and Parent PIN',
    () async {
      SharedPreferences.setMockInitialValues({
        'home_summary_student-1': '{"total_xp":100}',
        'upload_queue_v1': '[{"id":"q1"}]',
        'app_theme_preset_v1': 'pinkish',
        'sound_effects_enabled_v1': true,
        'parent_pin_hash_v1': 'abc123',
        'parent_pin_salt_v1': 'salt123',
      });

      final prefs = await SharedPreferences.getInstance();
      await SupabaseAuthRepository.clearUserSessionPrefs(prefs);

      expect(prefs.getString('home_summary_student-1'), isNull);
      expect(prefs.getString('upload_queue_v1'), isNull);
      expect(prefs.getString('app_theme_preset_v1'), 'pinkish');
      expect(prefs.getBool('sound_effects_enabled_v1'), isTrue);
      expect(prefs.getString('parent_pin_hash_v1'), 'abc123');
      expect(prefs.getString('parent_pin_salt_v1'), 'salt123');
    },
  );

  test(
    'Screen AsyncNotifierProviders surface errors immediately without silent retry delay',
    () async {
      final container = ProviderContainer(
        overrides: [
          planRepositoryProvider.overrideWithValue(_FailingPlanRepo()),
          arenaRepositoryProvider.overrideWithValue(_FailingArenaRepo()),
        ],
      );
      addTearDown(container.dispose);

      await expectLater(
        container.read(planWeekProvider.future),
        throwsException,
      );
      expect(container.read(planWeekProvider).hasError, isTrue);

      await expectLater(
        container.read(arenaLeaderboardProvider.future),
        throwsException,
      );
      expect(container.read(arenaLeaderboardProvider).hasError, isTrue);
    },
  );
}
