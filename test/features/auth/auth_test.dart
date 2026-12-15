import 'dart:async';
import 'dart:typed_data';

import 'package:final_boss/app.dart';
import 'package:final_boss/core/router/app_router.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/data/auth_repository.dart';
import 'package:final_boss/features/auth/domain/user_profile.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/submissions/data/image_processor.dart';
import 'package:final_boss/features/submissions/presentation/submissions_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

class _FakeImageProcessor implements ImageProcessor {
  _FakeImageProcessor(this.photo);

  final ProcessedPhoto? photo;

  @override
  Future<Result<ProcessedPhoto?>> pickAndCompress(ImageSource source) async {
    return Success(photo);
  }
}

class _FakeAuthRepository
    implements AuthRepository, RegistrationRepository {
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
  AppRole? registeredRole;
  String? registeredMentorId;
  String? registeredMentorCode;
  String? registeredStudentNickname;
  Uint8List? registeredAvatarBytes;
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
  Future<Result<UserProfile>> registerUser({
    required AppRole role,
    required String email,
    required String password,
    required String displayName,
    required String nickname,
    String? mentorId,
    String? mentorCode,
    String? studentNickname,
    String avatarKey = 'default',
    Uint8List? avatarBytes,
  }) async {
    registeredRole = role;
    registeredMentorId = mentorId;
    registeredMentorCode = mentorCode;
    registeredStudentNickname = studentNickname;
    registeredAvatarBytes = avatarBytes;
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

const _parentProfile = UserProfile(
  id: 'parent-1',
  role: AppRole.parent,
  displayName: 'Tigist',
  nickname: 'MomTigist',
  avatarKey: 'default',
  mentorId: null,
  linkedStudentId: 'student-1',
  timezone: 'Africa/Addis_Ababa',
);

// Tiny valid 1x1 PNG bytes for optional avatar pick test.
final _samplePhotoBytes = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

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

  testWidgets('2-page student registration validates, picks optional photo, and links mentor', (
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
        overrides: [
          authRepositoryProvider.overrideWithValue(repo),
          imageProcessorProvider.overrideWithValue(
            _FakeImageProcessor(
              ProcessedPhoto(bytes: _samplePhotoBytes, sha256Hex: 'abc'),
            ),
          ),
        ],
        child: const FinalBossApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Navigate to Register screen (Page 1).
    await tester.tap(find.text(AppStrings.registerButton));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.registerStep1Label), findsOneWidget);

    // Page 1 empty submit shows validation errors.
    await tester.ensureVisible(find.text(AppStrings.continueButton));
    await tester.tap(find.text(AppStrings.continueButton));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.displayNameError), findsOneWidget);
    expect(find.text(AppStrings.emailRequiredError), findsOneWidget);

    // Fill Page 1 details and advance to Page 2.
    await tester.enterText(find.byType(TextFormField).at(0), 'Abebe Kebede');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'abebe@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(2), 'secret123');
    await tester.ensureVisible(find.text(AppStrings.continueButton));
    await tester.tap(find.text(AppStrings.continueButton));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.registerStep2Label), findsOneWidget);

    // Pick optional profile photo.
    await tester.tap(find.text(AppStrings.addPhotoButton));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.changePhotoButton), findsOneWidget);

    // Fill nickname & pick second mentor, then submit.
    await tester.enterText(find.byType(TextFormField).at(0), 'FlashAbebe');
    await tester.ensureVisible(find.byType(DropdownButtonFormField<String>));
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Coach Sara (@CoachSara)').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text(AppStrings.registerButton));
    await tester.tap(find.text(AppStrings.registerButton));
    await tester.pumpAndSettle();

    expect(repo.registeredRole, AppRole.student);
    expect(repo.registeredMentorId, 'mentor-2');
    expect(repo.registeredAvatarBytes, _samplePhotoBytes);
    expect(find.text(AppStrings.navHome), findsOneWidget);
  });

  testWidgets('Mentor and Parent registration roles require invite code / student nickname', (
    tester,
  ) async {
    final mentorRepo = _FakeAuthRepository(
      registerResult: const Success(_mentorProfile),
    );
    addTearDown(mentorRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(mentorRepo)],
        child: const FinalBossApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.registerButton));
    await tester.pumpAndSettle();

    // Select Mentor role from dropdown on Page 1.
    await tester.tap(find.byType(DropdownButtonFormField<AppRole>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.roleMentor).last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Coach Dawit');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'dawit@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(2), 'secret123');
    await tester.ensureVisible(find.text(AppStrings.continueButton));
    await tester.tap(find.text(AppStrings.continueButton));
    await tester.pumpAndSettle();

    // Page 2 requires Mentor Invite Code.
    await tester.enterText(find.byType(TextFormField).at(0), 'CoachDawit');
    await tester.ensureVisible(find.text(AppStrings.registerButton));
    await tester.tap(find.text(AppStrings.registerButton));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.mentorCodeRequiredError), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(1), 'SECRET-99');
    await tester.ensureVisible(find.text(AppStrings.registerButton));
    await tester.tap(find.text(AppStrings.registerButton));
    await tester.pumpAndSettle();

    expect(mentorRepo.registeredRole, AppRole.mentor);
    expect(mentorRepo.registeredMentorCode, 'SECRET-99');
    expect(find.text(AppStrings.navDashboard), findsOneWidget);
  });

  testWidgets('Parent registration links student nickname and opens Parent View', (
    tester,
  ) async {
    final parentRepo = _FakeAuthRepository(
      registerResult: const Success(_parentProfile),
    );
    addTearDown(parentRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(parentRepo)],
        child: const FinalBossApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.registerButton));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<AppRole>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.roleParent).last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Tigist Kebede');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'tigist@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(2), 'secret123');
    await tester.ensureVisible(find.text(AppStrings.continueButton));
    await tester.tap(find.text(AppStrings.continueButton));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'MomTigist');
    await tester.enterText(find.byType(TextFormField).at(1), 'FlashAbebe');
    await tester.ensureVisible(find.text(AppStrings.registerButton));
    await tester.tap(find.text(AppStrings.registerButton));
    await tester.pumpAndSettle();

    expect(parentRepo.registeredRole, AppRole.parent);
    expect(parentRepo.registeredStudentNickname, 'FlashAbebe');
    expect(find.text(AppStrings.parentOverviewTitle), findsOneWidget);
    expect(find.text(AppStrings.parentReadOnlyBadge), findsOneWidget);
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
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'hana@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(2), 'secret123');
    await tester.ensureVisible(find.text(AppStrings.continueButton));
    await tester.tap(find.text(AppStrings.continueButton));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'HanaStar');
    await tester.ensureVisible(find.text(AppStrings.registerButton));
    await tester.tap(find.text(AppStrings.registerButton));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.registerCheckEmailNotice), findsOneWidget);
  });
}
