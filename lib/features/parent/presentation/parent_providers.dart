import 'package:final_boss/core/supabase/client.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/parent/data/parent_repository.dart';
import 'package:final_boss/features/parent/domain/parent_overview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final parentRepositoryProvider = Provider<ParentRepository>((ref) {
  if (!SupabaseBootstrap.isInitialized) {
    return const UnconfiguredParentRepository();
  }
  return SupabaseParentRepository(Supabase.instance.client);
});

final parentOverviewProvider = FutureProvider<ParentOverview>(
  retry: (_, _) => null,
  (ref) async {
    ref.watch(authControllerProvider.select((s) => s.profile?.id));
    final result = await ref.read(parentRepositoryProvider).fetchOverview();
    return switch (result) {
      Success(:final data) => data,
      Failure(:final message) => throw StateError(message),
    };
  },
);
