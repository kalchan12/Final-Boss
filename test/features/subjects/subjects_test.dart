import 'dart:async';

import 'package:final_boss/app.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/data/auth_repository.dart';
import 'package:final_boss/features/auth/domain/user_profile.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/mentor/data/mentor_student_repository.dart';
import 'package:final_boss/features/mentor/domain/mentor_student_models.dart';
import 'package:final_boss/features/mentor/presentation/mentor_student_providers.dart';
import 'package:final_boss/features/subjects/data/subject_repository.dart';
import 'package:final_boss/features/subjects/domain/subject.dart';
import 'package:final_boss/features/subjects/presentation/subject_picker.dart';
import 'package:final_boss/features/subjects/presentation/subject_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeMentorAuthRepository implements AuthRepository {
  final _controller = StreamController<bool>.broadcast();

  @override
  Stream<bool> get onAuthStateChanged => _controller.stream;

  @override
  Future<Result<UserProfile?>> loadCurrentProfile() async {
    return const Success(
      UserProfile(
        id: 'mentor-1',
        role: AppRole.mentor,
        displayName: 'Kal',
        nickname: 'CoachKal',
        avatarKey: 'shield',
        mentorId: null,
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

class _EmptyStudentsRepo implements MentorStudentRepository {
  @override
  Future<Result<StudentSummary>> createStudent(CreateStudentInput input) async {
    throw UnimplementedError();
  }

  @override
  Future<Result<List<StudentSummary>>> fetchStudents() async =>
      const Success([]);

  @override
  Future<Result<void>> resetStudentPassword({
    required String studentId,
    required String newPassword,
  }) async => const Success(null);

  @override
  Future<Result<void>> deleteStudent(String studentId) async =>
      const Success(null);
}

class _FakeSubjectRepository implements SubjectRepository {
  _FakeSubjectRepository([List<Subject>? initial])
    : subjects = List<Subject>.from(initial ?? const []);

  final List<Subject> subjects;

  @override
  Future<Result<Subject>> createSubject({
    required String name,
    required String colorHex,
    required String iconKey,
  }) async {
    final created = Subject(
      id: 'sub-${subjects.length + 1}',
      mentorId: 'mentor-1',
      name: name,
      colorHex: colorHex,
      iconKey: iconKey,
    );
    subjects.add(created);
    return Success(created);
  }

  @override
  Future<Result<void>> deleteSubject(String subjectId) async {
    subjects.removeWhere((s) => s.id == subjectId);
    return const Success(null);
  }

  @override
  Future<Result<List<Subject>>> fetchSubjects() async {
    return Success(List<Subject>.unmodifiable(subjects));
  }

  @override
  Future<Result<List<Subject>>> seedStarterSubjects() async {
    for (final s in Subject.starterSubjects) {
      if (subjects.every((existing) => existing.name != s.name)) {
        subjects.add(
          Subject(
            id: 'sub-${subjects.length + 1}',
            mentorId: 'mentor-1',
            name: s.name,
            colorHex: s.colorHex,
            iconKey: s.iconKey,
          ),
        );
      }
    }
    return Success(List<Subject>.unmodifiable(subjects));
  }
}

void main() {
  test('Subject model serializes and maps starter icons cleanly', () {
    const subject = Subject(
      id: 'sub-1',
      mentorId: 'mentor-1',
      name: 'Physics',
      colorHex: '#FFC845',
      iconKey: 'science',
    );
    final parsed = Subject.fromJson(subject.toJson());
    expect(parsed.name, 'Physics');
    expect(parsed.iconData, Icons.science_rounded);
  });

  testWidgets('Mentor can seed 6 starter subjects and create/delete custom', (
    tester,
  ) async {
    final authRepo = _FakeMentorAuthRepository();
    final subjectRepo = _FakeSubjectRepository();
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          mentorStudentRepositoryProvider.overrideWithValue(
            _EmptyStudentsRepo(),
          ),
          subjectRepositoryProvider.overrideWithValue(subjectRepo),
        ],
        child: const FinalBossApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.navStudents));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.manageSubjectsButton));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.subjectsEmptyTitle), findsOneWidget);

    await tester.tap(find.text(AppStrings.seedStarterSubjectsButton));
    await tester.pumpAndSettle();

    expect(find.text('English'), findsOneWidget);
    expect(find.text('Math'), findsOneWidget);
    expect(find.text('Physics'), findsOneWidget);
    expect(find.text('Chemistry'), findsOneWidget);
    expect(find.text('Biology'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('IT'), 150);
    expect(find.text('IT'), findsOneWidget);

    // Delete IT and confirm it disappears
    final deleteLast = find.byIcon(Icons.delete_outline_rounded).last;
    await tester.ensureVisible(deleteLast);
    await tester.pumpAndSettle();
    await tester.tap(deleteLast);
    await tester.pumpAndSettle();
    expect(find.text('IT'), findsNothing);
  });

  testWidgets('SubjectPicker lists subjects and triggers selection callback', (
    tester,
  ) async {
    final subjectRepo = _FakeSubjectRepository(const [
      Subject(
        id: 'sub-math',
        mentorId: 'mentor-1',
        name: 'Math',
        colorHex: '#7C5CFF',
        iconKey: 'calculate',
      ),
      Subject(
        id: 'sub-bio',
        mentorId: 'mentor-1',
        name: 'Biology',
        colorHex: '#2ED573',
        iconKey: 'biotech',
      ),
    ]);

    Subject? selected;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [subjectRepositoryProvider.overrideWithValue(subjectRepo)],
        child: MaterialApp(
          home: Scaffold(
            body: SubjectPicker(
              selectedSubjectId: null,
              onSelected: (s) => selected = s,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Math'));
    await tester.pumpAndSettle();
    expect(selected?.id, 'sub-math');
  });
}
