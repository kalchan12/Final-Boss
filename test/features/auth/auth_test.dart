import 'dart:async';

import 'package:final_boss/app.dart';
import 'package:final_boss/core/router/app_router.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/data/auth_repository.dart';
import 'package:final_boss/features/auth/domain/user_profile.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuthRepository
    implements AuthRepository, StudentRegistrationRepository {
  _FakeAuthRepository({
    this.initialProfile,
    this.loginResult,
    this.registerResult,
    this.mentors = const [
      MentorOption(
        id: 'mentor-1',
        displayName: 'Coach Kal',
        nickname: 'CoachKal',
      ),
    ],
  });

  UserProfile? initialProfile;
  Result<UserProfile>? loginResult;
  Result<UserProfile>? registerResult;
  final List<MentorOption> mentors;
  String? registeredMentorId;
  final StreamController<bool> _authController =
      StreamController<bool>.broadcast();

  bool signedOutCalled = false;

  @override
  Stream<bool> get onAuthStateChanged => _authController.stream;

  @override
  Future<Result<UserProfile?>> loadCurrentProfile() async {
    return Success(initialProfile);
  }

  @override
  Future<Result<UserProfile>> signIn({
    required String email,
    required String password,
  }) async {
    final result = loginResult!;
    if (result is Success<UserProfile>) {
      initialProfile = result.data;
      _authController.add(true);
    }
    return result;
  }

  @override
  Future<Result<List<MentorOption>>> fetchAvailableMentors() async {
    return Success(mentors);
  }

  @override
  Future<Result<UserProfile>> registerStudent({
    required String email,
    required String password,
    required String displayName,
    required String nickname,
    String? mentorId,
  }) async {
    registeredMentorId = mentorId;
    final result = registerResult!;
    if (result is Success<UserProfile>) {
      initialProfile = result.data;
      _authController.add(true);
    }
    return result;
  }

  @override
  Future<Result<void>> signOut() async {
    signedOutCalled = true;
    initialProfile = null;
    _authController.add(false);
    return const Success(null);
  }

  void dispose() {
    _authController.close();
  }
}

const _studentProfile = UserProfile(
  id: 'student-1',
  role: AppRole.student,
  displayName: 'Abebe',
  nickname: 'FlashAbebe',
  avatarKey: 'lion',
  mentorId: 'mentor-1',
  timezone: 'Africa/Addis_Ababa',
);

const _mentorProfile = UserProfile(
  id: 'mentor-1',
  role: AppRole.mentor,
  displayName: 'Kal',
  nickname: 'CoachKal',
  avatarKey: 'shield',
  mentorId: null,
  timezone: 'Africa/Addis_Ababa',
);

void main() {
  test('UserProfile parses valid JSON and rejects unknown role', () {
    final parsed = UserProfile.fromJson(_studentProfile.toJson());
    expect(parsed.id, 'student-1');
    expect(parsed.role, AppRole.student);
    expect(parsed.nickname, 'FlashAbebe');
    expect(parsed.mentorId, 'mentor-1');

    expect(
      () => UserProfile.fromJson({
        ..._studentProfile.toJson(),
        'role': 'admin',
      }),
      throwsFormatException,
    );
  });

  testWidgets('Login validates email and 8-char password before calling repo', (
    tester,
  ) async {
    final repo = _FakeAuthRepository(
      loginResult: const Failure(AppStrings.authInvalidCredentials),
    );
    addTearDown(repo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(repo)],
        child: const FinalBossApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Tap Log In with empty fields
    await tester.tap(find.text(AppStrings.loginButton));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.emailRequiredError), findsOneWidget);
    expect(find.text(AppStrings.passwordRequiredError), findsOneWidget);

    // Enter short password (< 8 chars)
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'student@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), '1234567');
    await tester.tap(find.text(AppStrings.loginButton));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.passwordTooShortError), findsOneWidget);

    // Enter valid-format credentials that fail on server -> shows friendly error
    await tester.enterText(find.byType(TextFormField).at(1), '12345678');
    await tester.tap(find.text(AppStrings.loginButton));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.authInvalidCredentials), findsOneWidget);
  });

  testWidgets('Student sign-in redirects to student shell and sign-out returns', (
    tester,
  ) async {
    final repo = _FakeAuthRepository(
      loginResult: const Success(_studentProfile),
    );
    addTearDown(repo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(repo)],
        child: const FinalBossApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'student@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
    await tester.tap(find.text(AppStrings.loginButton));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.navHome), findsOneWidget);
    expect(find.text(AppStrings.navPlan), findsOneWidget);
    expect(find.text(AppStrings.navArena), findsOneWidget);
    expect(find.text(AppStrings.navProfile), findsOneWidget);

    // Student cannot navigate to mentor routes
    final element = tester.element(find.text(AppStrings.navHome));
    final container = ProviderScope.containerOf(element);
    container.read(appRouterProvider).go(AppRoutes.mentorDashboard);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.navHome), findsOneWidget);

    // Sign out returns to login
    await tester.tap(find.byIcon(Icons.logout_rounded));
    await tester.pumpAndSettle();
    expect(repo.signedOutCalled, isTrue);
    expect(find.text(AppStrings.loginTitle), findsOneWidget);
  });

  testWidgets('Restored mentor session redirects directly to mentor shell', (
    tester,
  ) async {
    final repo = _FakeAuthRepository(initialProfile: _mentorProfile);
    addTearDown(repo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(repo)],
        child: const FinalBossApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.navDashboard), findsOneWidget);
    expect(find.text(AppStrings.navReview), findsOneWidget);
    expect(find.text(AppStrings.navStudents), findsOneWidget);

    // Mentor cannot navigate to student routes
    final element = tester.element(find.text(AppStrings.navDashboard));
    final container = ProviderScope.containerOf(element);
    container.read(appRouterProvider).go(AppRoutes.studentHome);
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.navDashboard), findsOneWidget);
  });

  testWidgets('Student can open Register screen, validate, and register', (
    tester,
  ) async {
    final repo = _FakeAuthRepository(
      registerResult: const Success(_studentProfile),
      mentors: const [
        MentorOption(
          id: 'mentor-1',
          displayName: 'Coach Kal',
          nickname: 'CoachKal',
        ),
        MentorOption(
          id: 'mentor-2',
          displayName: 'Coach Sara',
          nickname: 'CoachSara',
        ),
      ],
    );
    addTearDown(repo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(repo)],
        child: const FinalBossApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Navigate to Register screen.
    await tester.tap(find.text(AppStrings.registerButton));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.registerTitle), findsOneWidget);

    // Empty submit shows validation errors.
    await tester.ensureVisible(find.text(AppStrings.registerButton));
    await tester.tap(find.text(AppStrings.registerButton));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.displayNameError), findsOneWidget);
    expect(find.text(AppStrings.nicknameError), findsOneWidget);

    // Fill valid student details and pick second mentor.
    await tester.enterText(find.byType(TextFormField).at(0), 'Abebe Kebede');
    await tester.enterText(find.byType(TextFormField).at(1), 'FlashAbebe');
    await tester.enterText(
      find.byType(TextFormField).at(2),
      'abebe@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(3), 'secret123');

    await tester.ensureVisible(find.byType(DropdownButtonFormField<String>));
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Coach Sara (@CoachSara)').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text(AppStrings.registerButton));
    await tester.tap(find.text(AppStrings.registerButton));
    await tester.pumpAndSettle();

    expect(repo.registeredMentorId, 'mentor-2');
    expect(find.text(AppStrings.navHome), findsOneWidget);
  });

  testWidgets('Register screen shows confirmation notice when email verify needed', (
    tester,
  ) async {
    final repo = _FakeAuthRepository(
      registerResult: const Failure(AppStrings.registerCheckEmailNotice),
    );
    addTearDown(repo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(repo)],
        child: const FinalBossApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.registerButton));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Hana Bekele');
    await tester.enterText(find.byType(TextFormField).at(1), 'HanaStar');
    await tester.enterText(
      find.byType(TextFormField).at(2),
      'hana@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(3), 'secret123');

    await tester.ensureVisible(find.text(AppStrings.registerButton));
    await tester.tap(find.text(AppStrings.registerButton));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.registerCheckEmailNotice), findsOneWidget);
  });
}
