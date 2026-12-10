import 'package:final_boss/core/supabase/client.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/mentor/data/mentor_dashboard_repository.dart';
import 'package:final_boss/features/mentor/domain/mentor_overview_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final mentorDashboardRepositoryProvider = Provider<MentorDashboardRepository>(
  (ref) {
    if (!SupabaseBootstrap.isInitialized) {
      return const UnconfiguredMentorDashboardRepository();
    }
    return SupabaseMentorDashboardRepository(Supabase.instance.client);
  },
);

class MentorDashboardController
    extends AsyncNotifier<List<MentorStudentOverview>> {
  @override
  Future<List<MentorStudentOverview>> build() {
    ref.watch(authControllerProvider.select((s) => s.profile?.id));
    return _load();
  }

  Future<List<MentorStudentOverview>> _load() async {
    final repo = ref.read(mentorDashboardRepositoryProvider);
    final result = await repo.fetchOverview();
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

final mentorDashboardProvider =
    AsyncNotifierProvider<
      MentorDashboardController,
      List<MentorStudentOverview>
    >(MentorDashboardController.new, retry: (_, _) => null);
