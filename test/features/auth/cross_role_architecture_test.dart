import 'dart:async';

import 'package:final_boss/core/demo/demo_store.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/data/auth_repository.dart';
import 'package:final_boss/features/auth/domain/user_profile.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/mentor/data/mentor_dashboard_repository.dart';
import 'package:final_boss/features/mentor/data/mentor_student_repository.dart';
import 'package:final_boss/features/mentor/data/mock_test_repository.dart';
import 'package:final_boss/features/mentor/data/student_detail_repository.dart';
import 'package:final_boss/features/mentor/domain/mentor_overview_models.dart';
import 'package:final_boss/features/mentor/domain/mentor_student_models.dart';
import 'package:final_boss/features/mentor/domain/mock_test_models.dart';
import 'package:final_boss/features/mentor/domain/student_detail_models.dart';
import 'package:final_boss/features/mentor/presentation/mentor_dashboard_providers.dart';
import 'package:final_boss/features/mentor/presentation/mentor_student_providers.dart';
import 'package:final_boss/features/mentor/presentation/mock_test_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _AuthSwitchRepo implements AuthRepository {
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
      id: email.contains('b') ? 'mentor-b' : 'mentor-a',
      role: AppRole.mentor,
      displayName: email,
      nickname: email.split('@').first,
      avatarKey: 'default',
      mentorId: null,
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

class _AuthAwareStudentDetailRepo implements StudentDetailRepository {
  _AuthAwareStudentDetailRepo(this._auth);
  final _AuthSwitchRepo _auth;
  int fetchCount = 0;

  @override
  Future<Result<StudentDetailData>> fetchDetail(String studentId) async {
    fetchCount++;
    final viewer = _auth.current?.id ?? 'anon';
    return Success(
      StudentDetailData(
        adherence14d: const [],
        xpHistory: [
          XpHistoryEntry(
            amount: 50,
            reason: 'seen_by_$viewer',
            localDay: '2026-12-15',
          ),
        ],
        upcomingBlocks: const [],
        settings: const StudentDetailSettings(),
      ),
    );
  }

  @override
  Future<Result<void>> updateSettings({
    required String studentId,
    String? examDate,
    required int weeklySubmissionTarget,
    required double baselineReadiness,
    double? finalExamScore,
  }) async => const Success(null);
}

class _AuthAwareMockTestRepo implements MockTestRepository {
  _AuthAwareMockTestRepo(this._auth);
  final _AuthSwitchRepo _auth;

  @override
  Future<Result<List<MockTest>>> fetchMockTests(String studentId) async {
    final viewer = _auth.current?.id ?? 'anon';
    return Success([
      MockTest(
        id: 'mock-$viewer',
        studentId: studentId,
        title: 'Mock for $viewer',
        takenOn: '2026-12-14',
        scorePct: 88,
      ),
    ]);
  }

  @override
  Future<Result<MockTestOutcome>> addMockTest(AddMockTestInput input) async {
    throw UnimplementedError();
  }
}

class _SyncedMentorStudentRepo implements MentorStudentRepository {
  final List<StudentSummary> _students = [
    const StudentSummary(
      id: 'stu-1',
      displayName: 'Student One',
      nickname: 'stu_one',
      avatarKey: 'lion',
      timezone: 'Africa/Addis_Ababa',
    ),
  ];

  @override
  Future<Result<List<StudentSummary>>> fetchStudents() async =>
      Success(List.unmodifiable(_students));

  @override
  Future<Result<StudentSummary>> createStudent(CreateStudentInput input) async {
    final created = StudentSummary(
      id: 'stu-${_students.length + 1}',
      displayName: input.displayName,
      nickname: input.nickname,
      avatarKey: 'default',
      timezone: input.timezone,
    );
    _students.add(created);
    return Success(created);
  }

  @override
  Future<Result<void>> resetStudentPassword({
    required String studentId,
    required String newPassword,
  }) async => const Success(null);

  @override
  Future<Result<void>> deleteStudent(String studentId) async {
    _students.removeWhere((s) => s.id == studentId);
    return const Success(null);
  }
}

class _SyncedMentorDashboardRepo implements MentorDashboardRepository {
  _SyncedMentorDashboardRepo(this._studentRepo);
  final _SyncedMentorStudentRepo _studentRepo;
  int overviewFetches = 0;

  @override
  Future<Result<List<MentorStudentOverview>>> fetchOverview() async {
    overviewFetches++;
    return Success(
      _studentRepo._students
          .map(
            (s) => MentorStudentOverview(
              studentId: s.id,
              displayName: s.displayName,
              nickname: s.nickname,
              avatarKey: s.avatarKey,
              questScore: 70,
              streak: 3,
              freezes: 1,
              xpThisWeek: 120,
              totalXp: 300,
              level: 3,
              pendingReviews: 0,
            ),
          )
          .toList(),
    );
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'studentDetailProvider and studentMockTestsProvider re-scope when auth profile changes',
    () async {
      final authRepo = _AuthSwitchRepo();
      final detailRepo = _AuthAwareStudentDetailRepo(authRepo);
      final mockRepo = _AuthAwareMockTestRepo(authRepo);
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          studentDetailRepositoryProvider.overrideWithValue(detailRepo),
          mockTestRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(() {
        authRepo.dispose();
        container.dispose();
      });

      await container
          .read(authControllerProvider.notifier)
          .signIn(email: 'a@test.com', password: 'pw123');
      final firstDetail = await container.read(studentDetailProvider('stu-1').future);
      final firstMocks = await container.read(studentMockTestsProvider('stu-1').future);
      expect(firstDetail.xpHistory.first.reason, 'seen_by_mentor-a');
      expect(firstMocks.first.id, 'mock-mentor-a');

      await container
          .read(authControllerProvider.notifier)
          .signIn(email: 'b@test.com', password: 'pw123');
      final secondDetail = await container.read(studentDetailProvider('stu-1').future);
      final secondMocks = await container.read(studentMockTestsProvider('stu-1').future);
      expect(secondDetail.xpHistory.first.reason, 'seen_by_mentor-b');
      expect(secondMocks.first.id, 'mock-mentor-b');
    },
  );

  test(
    'MentorStudentsController createStudent and deleteStudent invalidate mentorDashboardProvider',
    () async {
      final studentRepo = _SyncedMentorStudentRepo();
      final dashboardRepo = _SyncedMentorDashboardRepo(studentRepo);
      final container = ProviderContainer(
        overrides: [
          mentorStudentRepositoryProvider.overrideWithValue(studentRepo),
          mentorDashboardRepositoryProvider.overrideWithValue(dashboardRepo),
        ],
      );
      addTearDown(container.dispose);

      // Keep mentorDashboardProvider subscribed like MentorDashboardScreen does.
      final sub = container.listen(mentorDashboardProvider, (_, _) {});
      addTearDown(sub.close);

      final initial = await container.read(mentorDashboardProvider.future);
      expect(initial.length, 1);

      await container
          .read(mentorStudentsProvider.notifier)
          .createStudent(
            const CreateStudentInput(
              email: 'hana@example.com',
              password: 'Password123!',
              displayName: 'Hana Tesfaye',
              nickname: 'hana_tesfaye',
            ),
          );

      final afterCreate = await container.read(mentorDashboardProvider.future);
      expect(afterCreate.length, 2);
      expect(afterCreate.any((s) => s.nickname == 'hana_tesfaye'), isTrue);

      final createdId = afterCreate
          .firstWhere((s) => s.nickname == 'hana_tesfaye')
          .studentId;
      await container
          .read(mentorStudentsProvider.notifier)
          .deleteStudent(createdId);

      final afterDelete = await container.read(mentorDashboardProvider.future);
      expect(afterDelete.length, 1);
      expect(dashboardRepo.overviewFetches, greaterThanOrEqualTo(3));
    },
  );

  test(
    'DemoStore registers a student & parent, enforces parent-only link guard, updates avatar, and builds linked ParentOverview',
    () {
      final store = DemoStore.instance;
      final savedUser = store.currentUser;
      final suffix = DateTime.now().microsecondsSinceEpoch.toString().substring(6);
      final studentNick = 'hana_$suffix';
      final parentNick = 'almaz_$suffix';
      String? createdStudentId;

      try {
        final registeredStudent = store.registerDemoUser(
          role: AppRole.student,
          displayName: 'Hana CrossRole',
          nickname: studentNick,
        );
        createdStudentId = registeredStudent.id;

        final updatedStudent = store.updateDemoAvatar(
          avatarPath: 'demo://avatars/hana.jpg',
        );
        expect(updatedStudent.avatarPath, 'demo://avatars/hana.jpg');

        // Students cannot call linkDemoParentToStudent.
        expect(
          () => store.linkDemoParentToStudent(studentNick),
          throwsFormatException,
        );

        // Register a parent initially linked to an existing student, then re-link
        // to the newly registered student via linkDemoParentToStudent.
        final initialTargetNick = store.students.first.nickname;
        final registeredParent = store.registerDemoUser(
          role: AppRole.parent,
          displayName: 'Almaz CrossRole',
          nickname: parentNick,
          studentNickname: initialTargetNick,
        );
        expect(registeredParent.role, AppRole.parent);
        expect(registeredParent.linkedStudentId, store.students.first.id);

        final linkedParent = store.linkDemoParentToStudent(studentNick);
        expect(linkedParent.linkedStudentId, registeredStudent.id);

        final overview = store.buildParentOverview();
        expect(overview.isLinked, isTrue);
        expect(overview.studentId, registeredStudent.id);
        expect(overview.studentDisplayName, 'Hana CrossRole');
        expect(overview.studentNickname, studentNick);
        expect(overview.avatarPath, 'demo://avatars/hana.jpg');
        expect(overview.mentorDisplayName, isNotEmpty);
      } finally {
        if (createdStudentId != null) {
          store.deleteDemoStudent(createdStudentId);
        }
        store.currentUser = savedUser;
      }
    },
  );
}
