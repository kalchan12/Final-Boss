import 'dart:async';

import 'package:final_boss/core/supabase/client.dart';
import 'package:final_boss/core/utils/date_helpers.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/domain/user_profile.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/home/presentation/home_providers.dart';
import 'package:final_boss/features/plan/data/plan_repository.dart';
import 'package:final_boss/features/plan/domain/study_block.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final planRepositoryProvider = Provider<PlanRepository>((ref) {
  if (!SupabaseBootstrap.isInitialized) {
    return const UnconfiguredPlanRepository();
  }
  return SupabasePlanRepository(Supabase.instance.client);
});

/// Overridable clock provider for deterministic date testing.
final todayDateProvider = Provider<DateTime>((ref) => DateHelpers.addisToday());

class SelectedDayNotifier extends Notifier<DateTime> {
  @override
  DateTime build() => ref.watch(todayDateProvider);

  void selectDay(DateTime day) => state = DateHelpers.dateOnly(day);

  void shiftWeek(int deltaWeeks) {
    final currentMonday = DateHelpers.mondayOfWeek(state);
    state = currentMonday.add(Duration(days: 7 * deltaWeeks));
  }
}

final selectedPlanDayProvider = NotifierProvider<SelectedDayNotifier, DateTime>(
  SelectedDayNotifier.new,
);

class PlanWeekController extends AsyncNotifier<List<StudyBlock>> {
  @override
  Future<List<StudyBlock>> build() async {
    ref.watch(authControllerProvider.select((s) => s.profile?.id));
    final selectedDay = ref.watch(selectedPlanDayProvider);
    final monday = DateHelpers.mondayOfWeek(selectedDay);
    return _loadWeek(monday);
  }

  Future<List<StudyBlock>> _loadWeek(DateTime monday) async {
    final repo = ref.read(planRepositoryProvider);
    final result = await repo.fetchWeekBlocks(monday);
    switch (result) {
      case Success(:final data):
        return data;
      case Failure(:final message):
        throw Exception(message);
    }
  }

  Future<void> refresh() async {
    final selectedDay = ref.read(selectedPlanDayProvider);
    final monday = DateHelpers.mondayOfWeek(selectedDay);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _loadWeek(monday));
  }

  void _syncHomeIfStudent() {
    if (ref.read(authControllerProvider).role == AppRole.student) {
      unawaited(ref.read(homeControllerProvider.notifier).refresh());
    }
  }

  Future<Result<List<StudyBlock>>> createBlock(StudyBlockDraft draft) async {
    final repo = ref.read(planRepositoryProvider);
    final result = await repo.createBlock(draft);
    if (!ref.mounted) return result;

    if (result is Success<List<StudyBlock>>) {
      await refresh();
      if (ref.mounted) _syncHomeIfStudent();
    }
    return result;
  }

  Future<Result<StudyBlock>> updateBlock({
    required String blockId,
    required StudyBlockDraft draft,
  }) async {
    final repo = ref.read(planRepositoryProvider);
    final result = await repo.updateBlock(blockId: blockId, draft: draft);
    if (!ref.mounted) return result;

    if (result is Success<StudyBlock>) {
      await refresh();
      if (ref.mounted) _syncHomeIfStudent();
    }
    return result;
  }

  Future<Result<void>> deleteBlock(String blockId) async {
    final repo = ref.read(planRepositoryProvider);
    final result = await repo.deleteBlock(blockId);
    if (!ref.mounted) return result;

    if (result is Success<void>) {
      final current = state.asData?.value ?? const <StudyBlock>[];
      state = AsyncData(current.where((b) => b.id != blockId).toList());
      _syncHomeIfStudent();
    }
    return result;
  }
}

final planWeekProvider =
    AsyncNotifierProvider<PlanWeekController, List<StudyBlock>>(
      PlanWeekController.new,
      retry: (_, _) => null,
    );
