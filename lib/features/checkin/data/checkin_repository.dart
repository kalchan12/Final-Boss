import 'dart:io';

import 'package:final_boss/core/demo/demo_store.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/checkin/domain/checkin_models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Contract for starting and completing study check-ins via Postgres RPCs.
abstract class CheckInRepository {
  Future<Result<CheckInSession>> startCheckIn(String blockId);

  Future<Result<CheckInCompletionSummary>> completeCheckIn(String blockId);
}

/// Supabase RPC implementation of [CheckInRepository].
class SupabaseCheckInRepository implements CheckInRepository {
  SupabaseCheckInRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Result<CheckInSession>> startCheckIn(String blockId) async {
    try {
      final raw = await _client.rpc<Map<String, dynamic>>(
        'start_check_in',
        params: {'p_block_id': blockId},
      );
      return Success(CheckInSession.fromJson(raw));
    } catch (error) {
      return Failure(_mapError(error, AppStrings.startSessionError));
    }
  }

  @override
  Future<Result<CheckInCompletionSummary>> completeCheckIn(
    String blockId,
  ) async {
    try {
      final raw = await _client.rpc<Map<String, dynamic>>(
        'complete_check_in',
        params: {'p_block_id': blockId},
      );
      return Success(CheckInCompletionSummary.fromJson(raw));
    } catch (error) {
      return Failure(_mapError(error, AppStrings.completeSessionError));
    }
  }

  String _mapError(Object error, String fallback) {
    if (error is SocketException) {
      return AppStrings.networkOfflineError;
    }
    if (error is PostgrestException && error.message.isNotEmpty) {
      return error.message;
    }
    return fallback;
  }
}

/// Offline placeholder repository when Supabase keys are not configured.
class UnconfiguredCheckInRepository implements CheckInRepository {
  const UnconfiguredCheckInRepository();

  @override
  Future<Result<CheckInSession>> startCheckIn(String blockId) async {
    try {
      return Success(DemoStore.instance.startDemoCheckIn(blockId));
    } on StateError catch (err) {
      return Failure(err.message);
    }
  }

  @override
  Future<Result<CheckInCompletionSummary>> completeCheckIn(
    String blockId,
  ) async {
    try {
      return Success(DemoStore.instance.completeDemoCheckIn(blockId));
    } on StateError catch (err) {
      return Failure(err.message);
    }
  }
}
