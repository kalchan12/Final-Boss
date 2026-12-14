import 'dart:typed_data';

import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_theme.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/subjects/data/subject_repository.dart';
import 'package:final_boss/features/subjects/domain/subject.dart';
import 'package:final_boss/features/subjects/presentation/subject_providers.dart';
import 'package:final_boss/features/submissions/data/image_processor.dart';
import 'package:final_boss/features/submissions/data/submissions_repository.dart';
import 'package:final_boss/features/submissions/data/upload_queue.dart';
import 'package:final_boss/features/submissions/domain/submission.dart';
import 'package:final_boss/features/submissions/presentation/submissions_providers.dart';
import 'package:final_boss/features/submissions/presentation/upload_work_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

class _MemoryQueueStore implements UploadQueueStore {
  final Map<String, Uint8List> _blobs = {};
  final List<QueuedSubmission> _entries = [];

  @override
  Future<QueuedSubmission> enqueue({
    required ProcessedPhoto photo,
    String? subjectId,
    String? subjectName,
    String? note,
    WorkSource workSource = WorkSource.schoolWorksheet,
    String? lastError,
  }) async {
    final id = 'q-${_entries.length + 1}';
    _blobs[id] = photo.bytes;
    final entry = QueuedSubmission(
      id: id,
      imageHash: photo.sha256Hex,
      queuedAtIso: '2026-12-08T10:00:00Z',
      subjectId: subjectId,
      subjectName: subjectName,
      note: note,
      workSource: workSource,
      lastError: lastError,
    );
    _entries.add(entry);
    return entry;
  }

  @override
  Future<List<QueuedSubmission>> loadQueue() async =>
      List<QueuedSubmission>.unmodifiable(_entries);

  @override
  Future<Uint8List?> readPhotoBytes(String queueId) async => _blobs[queueId];

  @override
  Future<void> remove(String queueId) async {
    _blobs.remove(queueId);
    _entries.removeWhere((e) => e.id == queueId);
  }
}

class _FakeSubjectRepo implements SubjectRepository {
  @override
  Future<Result<Subject>> createSubject({
    required String name,
    required String colorHex,
    required String iconKey,
  }) async => throw UnimplementedError();

  @override
  Future<Result<void>> deleteSubject(String subjectId) async =>
      const Success(null);

  @override
  Future<Result<List<Subject>>> fetchSubjects() async => const Success([
    Subject(
      id: 'sub-math',
      mentorId: 'm1',
      name: 'Math',
      colorHex: '#7C5CFF',
      iconKey: 'calculate',
    ),
  ]);

  @override
  Future<Result<List<Subject>>> seedStarterSubjects() async =>
      const Success([]);
}

class _FakePicker implements ImageProcessor {
  @override
  Future<Result<ProcessedPhoto?>> pickAndCompress(ImageSource source) async {
    final res = DefaultImageProcessor.validateAndWrapBytes(
      Uint8List.fromList([7, 8, 9]),
    );
    return switch (res) {
      Success(:final data) => Success(data),
      Failure(:final message) => Failure(message),
    };
  }
}

class _ToggleableSubmissionsRepo implements SubmissionsRepository {
  bool isOffline = true;
  final List<Submission> uploaded = [];

  @override
  Future<Result<List<Submission>>> fetchMySubmissions() async =>
      Success(List<Submission>.unmodifiable(uploaded));

  @override
  Future<Result<Submission>> submitWork({
    required ProcessedPhoto photo,
    String? subjectId,
    String? blockId,
    String? note,
    WorkSource workSource = WorkSource.schoolWorksheet,
  }) async {
    if (isOffline) {
      return const Failure(AppStrings.networkOfflineError);
    }
    final sub = Submission(
      id: 'sub-${uploaded.length + 1}',
      studentId: 'stu-1',
      storagePath: 'stu-1/q.jpg',
      status: SubmissionStatus.pending,
      bonusXp: 0,
      createdAt: DateTime(2026, 12, 8),
      subjectId: subjectId,
      subjectName: 'Math',
      note: note,
      workSource: workSource,
    );
    uploaded.insert(0, sub);
    return Success(sub);
  }
}

void main() {
  testWidgets('Offline submission queues locally and succeeds on retry', (
    tester,
  ) async {
    final queueStore = _MemoryQueueStore();
    final repo = _ToggleableSubmissionsRepo();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          subjectRepositoryProvider.overrideWithValue(_FakeSubjectRepo()),
          imageProcessorProvider.overrideWithValue(_FakePicker()),
          uploadQueueStoreProvider.overrideWithValue(queueStore),
          submissionsRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const UploadWorkScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.pickGalleryButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Math'));
    await tester.enterText(find.byType(TextField), 'Offline algebra sheet');

    await tester.drag(find.byType(ListView), const Offset(0, -350));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.submitWorkButton));
    await tester.pumpAndSettle();

    // Queued offline!
    expect(find.text('${AppStrings.queuedOfflineTitle} (1)'), findsOneWidget);
    expect(repo.uploaded, isEmpty);

    // Reconnect and retry
    repo.isOffline = false;
    await tester.tap(find.text(AppStrings.retryButton));
    await tester.pumpAndSettle();

    expect(find.text('${AppStrings.queuedOfflineTitle} (1)'), findsNothing);
    expect(repo.uploaded.length, 1);
    expect(find.text(AppStrings.statusPending), findsOneWidget);
  });
}
