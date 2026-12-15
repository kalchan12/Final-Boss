import 'package:final_boss/core/supabase/client.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/mentor/data/mock_test_repository.dart';
import 'package:final_boss/features/mentor/domain/mock_test_models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final mockTestRepositoryProvider = Provider<MockTestRepository>((ref) {
  if (!SupabaseBootstrap.isInitialized) {
    return const UnconfiguredMockTestRepository();
  }
  return SupabaseMockTestRepository(Supabase.instance.client);
});

final studentMockTestsProvider =
    FutureProvider.family<List<MockTest>, String>((ref, studentId) async {
      ref.watch(authControllerProvider.select((s) => s.profile?.id));
      final repo = ref.read(mockTestRepositoryProvider);
      final result = await repo.fetchMockTests(studentId);
      switch (result) {
        case Success(:final data):
          return data;
        case Failure(:final message):
          throw Exception(message);
      }
    }, retry: (_, _) => null);
