import 'dart:typed_data';

import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_theme.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/subjects/data/subject_repository.dart';
import 'package:final_boss/features/subjects/domain/subject.dart';
import 'package:final_boss/features/subjects/presentation/subject_providers.dart';
import 'package:final_boss/features/submissions/data/image_processor.dart';
import 'package:final_boss/features/submissions/data/submissions_repository.dart';
import 'package:final_boss/features/submissions/domain/submission.dart';
import 'package:final_boss/features/submissions/presentation/submissions_providers.dart';
import 'package:final_boss/features/submissions/presentation/upload_work_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

class _FakeSubjectRepository implements SubjectRepository {
  @override
  Future<Result<Subject>> createSubject({
    required String name,
    required String colorHex,
    required String iconKey,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<Result<void>> deleteSubject(String subjectId) async =>
      const Success(null);

  @override
  Future<Result<List<Subject>>> fetchSubjects() async => const Success([
    Subject(
      id: 'sub-chem',
      mentorId: 'mentor-1',
      name: 'Chemistry',
      colorHex: '#FF8A3D',
      iconKey: 'science',
    ),
  ]);

  @override
  Future<Result<List<Subject>>> seedStarterSubjects() async =>
      const Success([]);
}

class _FakeImageProcessor implements ImageProcessor {
  @override
  Future<Result<ProcessedPhoto?>> pickAndCompress(ImageSource source) async {
    final result = DefaultImageProcessor.validateAndWrapBytes(
      Uint8List.fromList([1, 2, 3, 4]),
    );
    return switch (result) {
      Success(:final data) => Success(data),
      Failure(:final message) => Failure(message),
    };
  }
}

class _FakeSubmissionsRepository implements SubmissionsRepository {
  _FakeSubmissionsRepository([List<Submission>? initial])
    : items = List<Submission>.from(initial ?? const []);

  final List<Submission> items;
  ProcessedPhoto? lastPhoto;
  WorkSource? lastWorkSource;

  @override
  Future<Result<List<Submission>>> fetchMySubmissions() async =>
      Success(List<Submission>.unmodifiable(items));

  @override
  Future<Result<Submission>> submitWork({
    required ProcessedPhoto photo,
    String? subjectId,
    String? blockId,
    String? note,
    WorkSource workSource = WorkSource.schoolWorksheet,
  }) async {
    lastPhoto = photo;
    lastWorkSource = workSource;
    final sub = Submission(
      id: 'sub-${items.length + 1}',
      studentId: 'student-1',
      storagePath: 'student-1/photo.jpg',
      status: SubmissionStatus.pending,
      bonusXp: 0,
      createdAt: DateTime(2026, 12, 8),
      subjectId: subjectId,
      subjectName: 'Chemistry',
      note: note,
      workSource: workSource,
    );
    items.insert(0, sub);
    return Success(sub);
  }
}

void main() {
  test('ImageProcessor validates 5 MB cap and computes SHA-256 hex digest', () {
    final valid = DefaultImageProcessor.validateAndWrapBytes(
      Uint8List.fromList([10, 20, 30]),
    );
    expect(valid, isA<Success<ProcessedPhoto>>());
    final photo = (valid as Success<ProcessedPhoto>).data;
    expect(photo.sha256Hex.length, 64);

    final oversized = DefaultImageProcessor.validateAndWrapBytes(
      Uint8List(DefaultImageProcessor.maxBytes + 1),
    );
    expect(oversized, isA<Failure<ProcessedPhoto>>());
  });

  testWidgets('UploadWorkScreen picks, submits with hash, and shows status', (
    tester,
  ) async {
    final submissionsRepo = _FakeSubmissionsRepository([
      Submission(
        id: 'old-rejected',
        studentId: 'student-1',
        storagePath: 'student-1/old.jpg',
        status: SubmissionStatus.rejected,
        bonusXp: 0,
        createdAt: DateTime(2026, 12, 7),
        subjectId: 'sub-chem',
        subjectName: 'Chemistry',
        feedback: 'Unclear photo',
      ),
    ]);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          subjectRepositoryProvider.overrideWithValue(
            _FakeSubjectRepository(),
          ),
          imageProcessorProvider.overrideWithValue(_FakeImageProcessor()),
          submissionsRepositoryProvider.overrideWithValue(submissionsRepo),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const UploadWorkScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Existing rejected submission with feedback & Try Again
    expect(find.text(AppStrings.statusRejected), findsOneWidget);
    expect(find.text('Unclear photo'), findsOneWidget);
    expect(find.text(AppStrings.tryAgainButton), findsOneWidget);

    // Pick photo, choose work source + Chemistry, add note, and submit
    await tester.tap(find.text(AppStrings.pickGalleryButton));
    await tester.pumpAndSettle();

    await tester.tap(find.text(WorkSource.studentQuestion.studentLabel));
    await tester.tap(find.text('Chemistry'));
    await tester.enterText(find.byType(TextField), 'Solved worksheet #2');

    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.submitWorkButton));
    await tester.pumpAndSettle();

    expect(submissionsRepo.lastPhoto?.sha256Hex.length, 64);
    expect(submissionsRepo.lastWorkSource, WorkSource.studentQuestion);
    expect(find.text(WorkSource.studentQuestion.studentLabel), findsWidgets);
    expect(find.text(AppStrings.statusPending), findsOneWidget);
    expect(find.text('Solved worksheet #2'), findsOneWidget);
  });
}
