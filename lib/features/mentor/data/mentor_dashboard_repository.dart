import 'dart:io';

import 'package:final_boss/core/demo/demo_store.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/mentor/domain/mentor_overview_models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Contract for loading the mentor dashboard overview.
abstract class MentorDashboardRepository {
  Future<Result<List<MentorStudentOverview>>> fetchOverview();
}

/// Supabase RPC implementation of [MentorDashboardRepository].
class SupabaseMentorDashboardRepository implements MentorDashboardRepository {
  SupabaseMentorDashboardRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Result<List<MentorStudentOverview>>> fetchOverview() async {
    try {
      final raw = await _client.rpc<List<dynamic>>('get_mentor_overview');
      final items = raw
          .cast<Map<String, dynamic>>()
          .map(MentorStudentOverview.fromJson)
          .toList();
      return Success(items);
    } catch (error) {
      if (error is SocketException) {
        return const Failure(AppStrings.networkOfflineError);
      }
      return const Failure(AppStrings.loadDashboardError);
    }
  }
}

/// Offline placeholder when Supabase keys are omitted.
class UnconfiguredMentorDashboardRepository
    implements MentorDashboardRepository {
  const UnconfiguredMentorDashboardRepository();

  @override
  Future<Result<List<MentorStudentOverview>>> fetchOverview() async {
    final store = DemoStore.instance;
    return Success([
      MentorStudentOverview(
        studentId: 'demo-stu-1',
        displayName: 'Abebe Kebede',
        nickname: 'FlashAbebe',
        avatarKey: 'lion',
        questScore: 74,
        streak: store.studentStreak,
        freezes: store.freezes,
        xpThisWeek: store.studentXp - 140,
        totalXp: store.studentXp,
        level: DemoStore.levelForXp(store.studentXp),
        pendingReviews: store.reviewQueue
            .where((r) => r.studentId == 'demo-stu-1')
            .length,
        lastActiveDate: 'Today',
      ),
      MentorStudentOverview(
        studentId: 'demo-stu-2',
        displayName: 'Sara Tadesse',
        nickname: 'StarSara',
        avatarKey: 'eagle',
        questScore: 68,
        streak: 6,
        freezes: 1,
        xpThisWeek: 145,
        totalXp: 280,
        level: DemoStore.levelForXp(280),
        pendingReviews: store.reviewQueue
            .where((r) => r.studentId == 'demo-stu-2')
            .length,
        lastActiveDate: 'Yesterday',
      ),
    ]);
  }
}
