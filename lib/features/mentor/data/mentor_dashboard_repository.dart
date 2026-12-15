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
      for (var i = 0; i < store.students.length; i++)
        () {
          final stu = store.students[i];
          final isPrimary = stu.id == 'demo-stu-1';
          final xp = isPrimary ? store.studentXp : 280;
          return MentorStudentOverview(
            studentId: stu.id,
            displayName: stu.displayName,
            nickname: stu.nickname,
            avatarKey: stu.avatarKey,
            avatarPath: stu.avatarPath,
            questScore: isPrimary ? 74 : 68,
            streak: isPrimary ? store.studentStreak : 6,
            freezes: isPrimary ? store.freezes : 1,
            xpThisWeek: isPrimary ? (store.studentXp - 140) : 145,
            totalXp: xp,
            level: DemoStore.levelForXp(xp),
            pendingReviews: store.reviewQueue
                .where((r) => r.studentId == stu.id)
                .length,
            lastActiveDate: isPrimary ? 'Today' : 'Yesterday',
          );
        }(),
    ]);
  }
}
