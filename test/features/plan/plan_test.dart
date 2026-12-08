import 'dart:async';

import 'package:final_boss/app.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/utils/date_helpers.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/data/auth_repository.dart';
import 'package:final_boss/features/auth/domain/user_profile.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/plan/data/plan_repository.dart';
import 'package:final_boss/features/plan/domain/study_block.dart';
import 'package:final_boss/features/plan/presentation/plan_providers.dart';
import 'package:final_boss/features/subjects/data/subject_repository.dart';
import 'package:final_boss/features/subjects/domain/subject.dart';
import 'package:final_boss/features/subjects/presentation/subject_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeStudentAuthRepository implements AuthRepository {
  final _controller = StreamController<bool>.broadcast();

  @override
  Stream<bool> get onAuthStateChanged => _controller.stream;

  @override
  Future<Result<UserProfile?>> loadCurrentProfile() async {
    return const Success(
      UserProfile(
        id: 'student-1',
        role: AppRole.student,
        displayName: 'Abebe',
        nickname: 'FlashAbebe',
        avatarKey: 'lion',
        mentorId: 'mentor-1',
        timezone: 'Africa/Addis_Ababa',
      ),
    );
  }

  @override
  Future<Result<UserProfile>> signIn({
    required String email,
    required String password,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<Result<void>> signOut() async => const Success(null);

  void dispose() => _controller.close();
}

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
      id: 'sub-math',
      mentorId: 'mentor-1',
      name: 'Math',
      colorHex: '#7C5CFF',
      iconKey: 'calculate',
    ),
  ]);

  @override
  Future<Result<List<Subject>>> seedStarterSubjects() async =>
      const Success([]);
}

class _FakePlanRepository implements PlanRepository {
  _FakePlanRepository([List<StudyBlock>? initial])
    : blocks = List<StudyBlock>.from(initial ?? const []);

  final List<StudyBlock> blocks;

  @override
  Future<Result<List<StudyBlock>>> fetchWeekBlocks(DateTime weekMonday) async {
    final start = DateHelpers.toIsoDate(weekMonday);
    final end = DateHelpers.toIsoDate(weekMonday.add(const Duration(days: 6)));
    final filtered = blocks
        .where(
          (b) =>
              b.plannedDate.compareTo(start) >= 0 &&
              b.plannedDate.compareTo(end) <= 0,
        )
        .toList();
    return Success(filtered);
  }

  @override
  Future<Result<List<StudyBlock>>> createBlock(StudyBlockDraft draft) async {
    final count = draft.repeatWeekly ? 4 : 1;
    final seriesId = draft.repeatWeekly ? DateHelpers.generateUuidV4() : null;
    final created = <StudyBlock>[];

    for (var i = 0; i < count; i++) {
      final block = StudyBlock(
        id: 'blk-${blocks.length + 1}',
        studentId: 'student-1',
        subjectId: draft.subjectId,
        title: draft.title,
        plannedDate: DateHelpers.toIsoDate(
          draft.plannedDate.add(Duration(days: 7 * i)),
        ),
        startTime: draft.startTime,
        durationMin: draft.durationMin,
        seriesId: seriesId,
        createdBy: 'student-1',
      );
      blocks.add(block);
      created.add(block);
    }

    return Success(created);
  }

  @override
  Future<Result<StudyBlock>> updateBlock({
    required String blockId,
    required StudyBlockDraft draft,
  }) async {
    final idx = blocks.indexWhere((b) => b.id == blockId);
    final updated = StudyBlock(
      id: blockId,
      studentId: 'student-1',
      subjectId: draft.subjectId,
      title: draft.title,
      plannedDate: DateHelpers.toIsoDate(draft.plannedDate),
      startTime: draft.startTime,
      durationMin: draft.durationMin,
      seriesId: blocks[idx].seriesId,
      createdBy: 'student-1',
    );
    blocks[idx] = updated;
    return Success(updated);
  }

  @override
  Future<Result<void>> deleteBlock(String blockId) async {
    blocks.removeWhere((b) => b.id == blockId);
    return const Success(null);
  }
}

void main() {
  test('DateHelpers computes Monday, ISO dates, and past-day checks', () {
    final wednesday = DateTime(2026, 12, 9);
    expect(DateHelpers.mondayOfWeek(wednesday), DateTime(2026, 12, 7));
    expect(DateHelpers.toIsoDate(wednesday), '2026-12-09');
    expect(DateHelpers.isPastDay(DateTime(2026, 12, 8), wednesday), isTrue);
    expect(DateHelpers.isPastDay(wednesday, wednesday), isFalse);
  });

  testWidgets('Student creates 4-week recurring block and past days are read-only', (
    tester,
  ) async {
    final fixedToday = DateTime(2026, 12, 9); // Wednesday
    final authRepo = _FakeStudentAuthRepository();
    final planRepo = _FakePlanRepository([
      const StudyBlock(
        id: 'past-blk',
        studentId: 'student-1',
        subjectId: 'sub-math',
        title: 'Yesterday Algebra',
        plannedDate: '2026-12-08',
        startTime: '15:00:00',
        durationMin: 30,
        createdBy: 'student-1',
      ),
    ]);
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          todayDateProvider.overrideWithValue(fixedToday),
          authRepositoryProvider.overrideWithValue(authRepo),
          subjectRepositoryProvider.overrideWithValue(
            _FakeSubjectRepository(),
          ),
          planRepositoryProvider.overrideWithValue(planRepo),
        ],
        child: const FinalBossApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Open Plan tab (starts on Wednesday Dec 9)
    await tester.tap(find.text(AppStrings.navPlan));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.planEmptyTitle), findsOneWidget);

    // Add a recurring 4-week block
    await tester.tap(find.text(AppStrings.addBlockButton));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Math'));
    await tester.enterText(
      find.byType(TextFormField).first,
      'Quadratic Equations',
    );
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.saveBlockButton));
    await tester.pumpAndSettle();

    expect(find.text('Quadratic Equations'), findsOneWidget);
    expect(planRepo.blocks.where((b) => b.seriesId != null).length, 4);

    // Switch to Tuesday Dec 8 (past day) -> read-only banner, no add/edit/delete
    await tester.tap(find.text('8'));
    await tester.pumpAndSettle();
    expect(find.text('Yesterday Algebra'), findsOneWidget);
    expect(find.text(AppStrings.planPastReadOnly), findsOneWidget);
    expect(find.byIcon(Icons.edit_outlined), findsNothing);
    expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
    expect(find.text(AppStrings.addBlockButton), findsNothing);
  });
}
