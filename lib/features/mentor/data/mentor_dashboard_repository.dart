import 'dart:io';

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
  Future<Result<List<MentorStudentOverview>>> fetchOverview() async =>
      const Success([]);
}
