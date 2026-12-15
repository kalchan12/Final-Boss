import 'dart:async';
import 'dart:io';

import 'package:final_boss/core/demo/demo_store.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/domain/user_profile.dart';
import 'package:final_boss/features/parent/domain/parent_overview.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Read-only repository for linked parent progress views.
abstract class ParentRepository {
  Future<Result<ParentOverview>> fetchOverview();
}

/// Optional link/re-link contract for parents to bind a student by nickname.
abstract interface class ParentLinkRepository {
  Future<Result<UserProfile>> linkStudentByNickname(String studentNickname);
}

/// Supabase-backed parent overview repository.
class SupabaseParentRepository
    implements ParentRepository, ParentLinkRepository {
  const SupabaseParentRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Result<ParentOverview>> fetchOverview() async {
    try {
      final raw = await _client
          .rpc('get_parent_overview')
          .timeout(const Duration(seconds: 8));
      if (raw is Map<String, dynamic>) {
        return Success(ParentOverview.fromJson(raw));
      }
      return const Failure(AppStrings.parentLoadError);
    } on SocketException {
      return const Failure(AppStrings.networkOfflineError);
    } on TimeoutException {
      return const Failure(AppStrings.networkOfflineError);
    } on PostgrestException catch (e) {
      return Failure(
        e.message.isNotEmpty ? e.message : AppStrings.parentLoadError,
      );
    } catch (_) {
      return const Failure(AppStrings.parentLoadError);
    }
  }

  @override
  Future<Result<UserProfile>> linkStudentByNickname(
    String studentNickname,
  ) async {
    try {
      final raw = await _client.rpc(
        'link_parent_to_student',
        params: {'p_student_nickname': studentNickname.trim()},
      );
      if (raw is Map<String, dynamic>) {
        return Success(UserProfile.fromJson(raw));
      }
      return const Failure(AppStrings.registerStudentNotFound);
    } on SocketException {
      return const Failure(AppStrings.networkOfflineError);
    } on PostgrestException catch (e) {
      final msg = e.message.toLowerCase();
      if (msg.contains('no student found')) {
        return const Failure(AppStrings.registerStudentNotFound);
      }
      return Failure(
        e.message.isNotEmpty ? e.message : AppStrings.parentLoadError,
      );
    } catch (_) {
      return const Failure(AppStrings.parentLoadError);
    }
  }
}

/// Offline preview parent overview repository backed by [DemoStore].
class UnconfiguredParentRepository
    implements ParentRepository, ParentLinkRepository {
  const UnconfiguredParentRepository();

  @override
  Future<Result<ParentOverview>> fetchOverview() async {
    return Success(DemoStore.instance.buildParentOverview());
  }

  @override
  Future<Result<UserProfile>> linkStudentByNickname(
    String studentNickname,
  ) async {
    try {
      return Success(
        DemoStore.instance.linkDemoParentToStudent(studentNickname),
      );
    } on FormatException catch (e) {
      return Failure(e.message);
    }
  }
}
