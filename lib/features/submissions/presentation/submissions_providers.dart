import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/supabase/client.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/submissions/data/image_processor.dart';
import 'package:final_boss/features/submissions/data/submissions_repository.dart';
import 'package:final_boss/features/submissions/data/upload_queue.dart';
import 'package:final_boss/features/submissions/domain/submission.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final imageProcessorProvider = Provider<ImageProcessor>(
  (ref) => DefaultImageProcessor(),
);

final uploadQueueStoreProvider = Provider<UploadQueueStore>(
  (ref) => LocalUploadQueueStore(),
);

final submissionsRepositoryProvider = Provider<SubmissionsRepository>((ref) {
  if (!SupabaseBootstrap.isInitialized) {
    return const UnconfiguredSubmissionsRepository();
  }
  return SupabaseSubmissionsRepository(Supabase.instance.client);
});

class UploadQueueController extends AsyncNotifier<List<QueuedSubmission>> {
  bool _isFlushing = false;

  @override
  Future<List<QueuedSubmission>> build() {
    ref.watch(authControllerProvider.select((s) => s.profile?.id));
    return ref.read(uploadQueueStoreProvider).loadQueue();
  }

  Future<QueuedSubmission> enqueue({
    required ProcessedPhoto photo,
    String? subjectId,
    String? subjectName,
    String? note,
    WorkSource workSource = WorkSource.schoolWorksheet,
    String? lastError,
  }) async {
    final store = ref.read(uploadQueueStoreProvider);
    final entry = await store.enqueue(
      photo: photo,
      subjectId: subjectId,
      subjectName: subjectName,
      note: note,
      workSource: workSource,
      lastError: lastError,
    );
    if (ref.mounted) {
      final current = state.asData?.value ?? const <QueuedSubmission>[];
      state = AsyncData([...current, entry]);
    }
    return entry;
  }

  Future<Result<Submission>> retryItem(QueuedSubmission item) async {
    final store = ref.read(uploadQueueStoreProvider);
    final bytes = await store.readPhotoBytes(item.id);
    if (bytes == null) {
      await store.remove(item.id);
      if (ref.mounted) {
        final current = state.asData?.value ?? const <QueuedSubmission>[];
        state = AsyncData(current.where((e) => e.id != item.id).toList());
      }
      return const Failure(AppStrings.uploadError);
    }

    final result = await ref
        .read(mySubmissionsProvider.notifier)
        .submitWork(
          photo: ProcessedPhoto(bytes: bytes, sha256Hex: item.imageHash),
          subjectId: item.subjectId,
          note: item.note,
          workSource: item.workSource,
        );

    if (!ref.mounted) return result;

    if (result is Success<Submission>) {
      await store.remove(item.id);
      final current = state.asData?.value ?? const <QueuedSubmission>[];
      state = AsyncData(current.where((e) => e.id != item.id).toList());
    }
    return result;
  }

  Future<int> retryAll() async {
    if (_isFlushing) return 0;
    _isFlushing = true;
    try {
      final items = List<QueuedSubmission>.from(
        state.asData?.value ?? const <QueuedSubmission>[],
      );
      var succeeded = 0;
      for (final item in items) {
        final res = await retryItem(item);
        if (res is Success<Submission>) {
          succeeded++;
        }
      }
      return succeeded;
    } finally {
      _isFlushing = false;
    }
  }

  Future<void> discard(String queueId) async {
    await ref.read(uploadQueueStoreProvider).remove(queueId);
    if (!ref.mounted) return;
    final current = state.asData?.value ?? const <QueuedSubmission>[];
    state = AsyncData(current.where((e) => e.id != queueId).toList());
  }
}

final uploadQueueProvider =
    AsyncNotifierProvider<UploadQueueController, List<QueuedSubmission>>(
      UploadQueueController.new,
      retry: (_, _) => null,
    );

class MySubmissionsController extends AsyncNotifier<List<Submission>> {
  @override
  Future<List<Submission>> build() {
    ref.watch(authControllerProvider.select((s) => s.profile?.id));
    return _load();
  }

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
    WorkSource workSource = WorkSource.schoolWorksheet,
  }) async {
    final repo = ref.read(submissionsRepositoryProvider);
    final result = await repo.submitWork(
      photo: photo,
      subjectId: subjectId,
      blockId: blockId,
      note: note,
      workSource: workSource,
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
      retry: (_, _) => null,
    );
