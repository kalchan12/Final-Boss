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

class _FakeMentorStudentRepository implements MentorStudentRepository {
  _FakeMentorStudentRepository({
    List<StudentSummary>? initialStudents,
    this.failFetch = false,
    this.createError,
  }) : students = List<StudentSummary>.from(initialStudents ?? const []);

  final List<StudentSummary> students;
  bool failFetch;
  String? createError;
  CreateStudentInput? lastInput;

  @override
  Future<Result<List<StudentSummary>>> fetchStudents() async {
    if (failFetch) {
      return const Failure(AppStrings.loadStudentsError);
    }
    return Success(List<StudentSummary>.unmodifiable(students));
  }

  @override
  Future<Result<StudentSummary>> createStudent(CreateStudentInput input) async {
    lastInput = input;
    if (createError != null) {
      return Failure(createError!);
    }
    final created = StudentSummary(
      id: 'student-${students.length + 1}',
      displayName: input.displayName,
      nickname: input.nickname,
      avatarKey: 'default',
      timezone: input.timezone,
    );
    students.add(created);
    return Success(created);
  }

  @override
  Future<Result<void>> resetStudentPassword({
    required String studentId,
    required String newPassword,
  }) async => const Success(null);

  @override
  Future<Result<void>> deleteStudent(String studentId) async {
    students.removeWhere((s) => s.id == studentId);
    return const Success(null);
  }
}

void main() {
  test('StudentSummary and CreateStudentInput serialize correctly', () {
    const input = CreateStudentInput(
      email: ' sara@example.com ',
      password: 'password123',
      displayName: ' Sara T. ',
      nickname: ' AceSara ',
      examDate: '2027-01-27',
    );

    final json = input.toJson();
    expect(json['email'], 'sara@example.com');
    expect(json['display_name'], 'Sara T.');
    expect(json['nickname'], 'AceSara');
    expect(json['grade'], 11);
    expect(json['exam_date'], '2027-01-27');

    final summary = StudentSummary.fromJson({
      'id': 'stu-1',
      'display_name': 'Sara T.',
      'nickname': 'AceSara',
      'avatar_key': 'default',
      'timezone': 'Africa/Addis_Ababa',
    });
    expect(summary.toJson()['nickname'], 'AceSara');
  });

  testWidgets('Mentor views empty state, validates, and creates a student', (
    tester,
  ) async {
    final authRepo = _FakeMentorAuthRepository();
    final studentRepo = _FakeMentorStudentRepository();
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          mentorStudentRepositoryProvider.overrideWithValue(studentRepo),
        ],
        child: const FinalBossApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Open Students tab
    await tester.tap(find.text(AppStrings.navStudents));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.mentorStudentsEmptyTitle), findsOneWidget);

    // Navigate to Add Student screen
    await tester.tap(find.text(AppStrings.addStudentButton));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.addStudentTitle), findsOneWidget);

    // Submitting empty form triggers validation errors
    await tester.ensureVisible(find.text(AppStrings.createStudentSubmit));
    await tester.tap(find.text(AppStrings.createStudentSubmit));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.displayNameError), findsOneWidget);
    expect(find.text(AppStrings.nicknameError), findsOneWidget);

    // Fill valid student details
    await tester.enterText(find.byType(TextFormField).at(0), 'Abebe Kebede');
    await tester.enterText(find.byType(TextFormField).at(1), 'FlashAbebe');
    await tester.enterText(
      find.byType(TextFormField).at(2),
      'abebe@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(3), 'password123');

    await tester.ensureVisible(find.text(AppStrings.createStudentSubmit));
    await tester.tap(find.text(AppStrings.createStudentSubmit));
    await tester.pumpAndSettle();

    // Returned to Students list with new student displayed
    expect(studentRepo.lastInput?.nickname, 'FlashAbebe');
    expect(find.text('Abebe Kebede'), findsOneWidget);
    expect(find.text('@FlashAbebe'), findsOneWidget);
  });

  testWidgets('Mentor students tab shows retry state when loading fails', (
    tester,
  ) async {
    final authRepo = _FakeMentorAuthRepository();
    final studentRepo = _FakeMentorStudentRepository(failFetch: true);
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          mentorStudentRepositoryProvider.overrideWithValue(studentRepo),
        ],
        child: const FinalBossApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.navStudents));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.loadStudentsError), findsOneWidget);
    expect(find.text(AppStrings.retryButton), findsOneWidget);
  });

  testWidgets('AddStudentScreen displays server error without leaving screen', (
    tester,
  ) async {
    final authRepo = _FakeMentorAuthRepository();
    final studentRepo = _FakeMentorStudentRepository(
      createError: 'That nickname is already taken.',
    );
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          mentorStudentRepositoryProvider.overrideWithValue(studentRepo),
        ],
        child: const FinalBossApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.navStudents));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.addStudentButton));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Sara T.');
    await tester.enterText(find.byType(TextFormField).at(1), 'AceSara');
    await tester.enterText(
      find.byType(TextFormField).at(2),
      'sara@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(3), 'password123');

    await tester.ensureVisible(find.text(AppStrings.createStudentSubmit));
    await tester.tap(find.text(AppStrings.createStudentSubmit));
    await tester.pumpAndSettle();

    expect(find.text('That nickname is already taken.'), findsOneWidget);
    expect(find.text(AppStrings.addStudentTitle), findsOneWidget);
  });
}
