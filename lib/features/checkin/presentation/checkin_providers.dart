import 'package:final_boss/core/supabase/client.dart';
import 'package:final_boss/features/checkin/data/checkin_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final checkInRepositoryProvider = Provider<CheckInRepository>((ref) {
  if (!SupabaseBootstrap.isInitialized) {
    return const UnconfiguredCheckInRepository();
  }
  return SupabaseCheckInRepository(Supabase.instance.client);
});
