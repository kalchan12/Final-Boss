import 'dart:async';
import 'dart:typed_data';

import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/data/auth_repository.dart';
import 'package:final_boss/features/auth/domain/user_profile.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/plan/data/plan_repository.dart';
import 'package:final_boss/features/plan/domain/study_block.dart';
import 'package:final_boss/features/plan/presentation/plan_providers.dart';
import 'package:final_boss/features/submissions/data/image_processor.dart';
import 'package:final_boss/features/submissions/data/submissions_repository.dart';
import 'package:final_boss/features/submissions/data/upload_queue.dart';
import 'package:final_boss/features/submissions/domain/submission.dart';
import 'package:final_boss/features/submissions/presentation/submissions_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _SwitchableAuthRepo implements AuthRepository {
  final _ctrl = StreamController<bool>.broadcast();
  UserProfile? current;

  @override
  Stream<bool> get onAuthStateChanged => _ctrl.stream;

  @override
  Future<Result<UserProfile?>> loadCurrentProfile() async => Success(current);

  @override
  Future<Result<UserProfile>> signIn({
    required String email,
    required String password,
  }) async {
    current = UserProfile(
      id: email.contains('sara') ? 'stu-sara' : 'stu-abebe',
      role: AppRole.student,
      displayName: email,
      nickname: email.split('@').first,
      avatarKey: 'lion',
      mentorId: 'mentor-1',
      timezone: 'Africa/Addis_Ababa',
    );
    return Success(current!);
  }

  @override
  Future<Result<void>> signOut() async {
    current = null;
    _ctrl.add(false);
    return const Success(null);
  }

  void dispose() => _ctrl.close();
}

class _ScopedPlanRepo extends UnconfiguredPlanRepository {
  _ScopedPlanRepo(this.authRepo);
  final _SwitchableAuthRepo authRepo;

  @override
  Future<Result<List<StudyBlock>>> fetchWeekBlocks(DateTime weekStart) async {
    final uid = authRepo.current?.id ?? 'none';
    return Success([
      StudyBlock(
        id: 'blk-$uid',
        studentId: uid,
        subjectId: 'sub-1',
        title: 'Block for $uid',
        plannedDate: '2026-12-10',
        startTime: '16:00:00',
        durationMin: 45,
        createdBy: uid,
      ),
    ]);
  }
}

class _InMemoryQueueStore implements UploadQueueStore {
  final List<QueuedSubmission> _items = [];

  @override
  Future<List<QueuedSubmission>> loadQueue() async => List.unmodifiable(_items);

  @override
  Future<QueuedSubmission> enqueue({
    required ProcessedPhoto photo,
    String? subjectId,
    String? subjectName,
    String? note,
    WorkSource workSource = WorkSource.schoolWorksheet,
    String? lastError,
  }) async {
    final item = QueuedSubmission(
      id: 'q-${_items.length + 1}',
      imageHash: photo.sha256Hex,
      queuedAtIso: DateTime.now().toUtc().toIso8601String(),
      subjectId: subjectId,
      subjectName: subjectName,
      note: note,
      workSource: workSource,
      lastError: lastError,
    );
    _items.add(item);
    return item;
  }

  @override
  Future<Uint8List?> readPhotoBytes(String id) async => Uint8List.fromList([1, 2, 3]);

  @override
  Future<void> remove(String id) async => _items.removeWhere((e) => e.id == id);
}

class _SlowSubmissionsRepo implements SubmissionsRepository {
  int submitCount = 0;

  @override
  Future<Result<List<Submission>>> fetchMySubmissions() async => const Success([]);

  @override
  Future<Result<Submission>> submitWork({
    required ProcessedPhoto photo,
    String? subjectId,
    String? blockId,
    String? note,
    WorkSource workSource = WorkSource.schoolWorksheet,
  }) async {
    submitCount++;
    await Future<void>.delayed(const Duration(milliseconds: 25));
    return Success(
      Submission(
        id: 'sub-$submitCount',
        studentId: 'stu-1',
        storagePath: 'stu-1/$submitCount.jpg',
        status: SubmissionStatus.pending,
        bonusXp: 0,
        createdAt: DateTime.now().toUtc(),
      ),
    );
  }
}

void main() {
  test('Account switch automatically resets and reloads user-scoped providers', () async {
    final authRepo = _SwitchableAuthRepo();
    addTearDown(authRepo.dispose);

    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(authRepo),
        planRepositoryProvider.overrideWithValue(_ScopedPlanRepo(authRepo)),
      ],
    );
    addTearDown(container.dispose);

    await container
        .read(authControllerProvider.notifier)
        .signIn(email: 'abebe@test.local', password: 'password123');
    final abebeBlocks = await container.read(planWeekProvider.future);
    expect(abebeBlocks.single.title, 'Block for stu-abebe');

    await container.read(authControllerProvider.notifier).signOut();
    await container
        .read(authControllerProvider.notifier)
        .signIn(email: 'sara@test.local', password: 'password123');
    final saraBlocks = await container.read(planWeekProvider.future);
    expect(saraBlocks.single.title, 'Block for stu-sara');
  });

  test('UploadQueueController.retryAll ignores concurrent second flush', () async {
    final store = _InMemoryQueueStore();
    await store.enqueue(
      photo: ProcessedPhoto(bytes: Uint8List.fromList([1, 2, 3]), sha256Hex: 'abc'),
    );
    final repo = _SlowSubmissionsRepo();

    final container = ProviderContainer(
      overrides: [
        uploadQueueStoreProvider.overrideWithValue(store),
        submissionsRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);

    await container.read(uploadQueueProvider.future);
    final ctrl = container.read(uploadQueueProvider.notifier);

    final results = await Future.wait([ctrl.retryAll(), ctrl.retryAll()]);
    expect(repo.submitCount, 1);
    expect(results, containsAll([1, 0]));
  });
}
