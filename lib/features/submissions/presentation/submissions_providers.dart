import 'package:final_boss/core/supabase/client.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/submissions/data/image_processor.dart';
import 'package:final_boss/features/submissions/data/submissions_repository.dart';
import 'package:final_boss/features/submissions/domain/submission.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final imageProcessorProvider = Provider<ImageProcessor>(
  (ref) => DefaultImageProcessor(),
);

final submissionsRepositoryProvider = Provider<SubmissionsRepository>((ref) {
  if (!SupabaseBootstrap.isInitialized) {
    return const UnconfiguredSubmissionsRepository();
  }
  return SupabaseSubmissionsRepository(Supabase.instance.client);
});

class MySubmissionsController extends AsyncNotifier<List<Submission>> {
  @override
  Future<List<Submission>> build() => _load();

  Future<List<Submission>> _load() async {
    final repo = ref.read(submissionsRepositoryProvider);
    final result = await repo.fetchMySubmissions();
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

  Future<Result<Submission>> submitWork({
    required ProcessedPhoto photo,
    String? subjectId,
    String? blockId,
    String? note,
  }) async {
    final repo = ref.read(submissionsRepositoryProvider);
    final result = await repo.submitWork(
      photo: photo,
      subjectId: subjectId,
      blockId: blockId,
      note: note,
    );
    if (!ref.mounted) return result;

    if (result case Success(:final data)) {
      final current = state.asData?.value ?? const <Submission>[];
      state = AsyncData([data, ...current]);
    }
    return result;
  }
}

final mySubmissionsProvider =
    AsyncNotifierProvider<MySubmissionsController, List<Submission>>(
      MySubmissionsController.new,
    );
