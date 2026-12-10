import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_theme.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/mentor/data/mock_test_repository.dart';
import 'package:final_boss/features/mentor/domain/mock_test_models.dart';
import 'package:final_boss/features/mentor/domain/student_detail_models.dart';
import 'package:final_boss/features/mentor/presentation/mentor_student_detail_screen.dart';
import 'package:final_boss/features/mentor/presentation/mock_test_providers.dart';
import 'package:final_boss/features/profile/data/profile_repository.dart';
import 'package:final_boss/features/profile/domain/badge_item.dart';
import 'package:final_boss/features/profile/domain/quest_score.dart';
import 'package:final_boss/features/profile/presentation/profile_providers.dart';
import 'package:final_boss/features/subjects/data/subject_repository.dart';
import 'package:final_boss/features/subjects/domain/subject.dart';
import 'package:final_boss/features/subjects/presentation/subject_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeProfileRepo implements ProfileRepository {
  @override
  Future<Result<QuestScore>> fetchQuestScore({String? studentId}) async {
    return const Success(
      QuestScore(
        total: 75,
        effort: 35,
        readiness: 40,
        consistencyPts: 15,
        streakPts: 5,
        workPts: 15,
        readinessPct: 80,
        isLocked: false,
        tip: 'Keep studying!',
      ),
    );
  }

  @override
  Future<Result<List<BadgeItem>>> fetchBadges({String? studentId}) async =>
      const Success([]);

  @override
  Future<Result<List<XpHistoryEntry>>> fetchMyXpHistory({
    int limit = 20,
  }) async => const Success([]);
}

class _FakeSubjectRepo implements SubjectRepository {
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
  Future<Result<List<Subject>>> fetchSubjects() async => const Success([]);

  @override
  Future<Result<List<Subject>>> seedStarterSubjects() async =>
      const Success([]);
}

class _FakeMockTestRepo implements MockTestRepository {
  _FakeMockTestRepo(this.items);

  final List<MockTest> items;
  bool awardedBossBonus = false;

  @override
  Future<Result<List<MockTest>>> fetchMockTests(String studentId) async =>
      Success(List<MockTest>.unmodifiable(items));

  @override
  Future<Result<MockTestOutcome>> addMockTest(AddMockTestInput input) async {
    final prev = items.isNotEmpty ? items.first.scorePct : null;
    final bossBonus = prev != null && input.scorePct > prev;
    awardedBossBonus = bossBonus;

    final created = MockTest(
      id: 'mock-${items.length + 1}',
      studentId: input.studentId,
      title: input.title,
      takenOn: input.takenOn,
      scorePct: input.scorePct,
      subjectId: input.subjectId,
    );
    items.insert(0, created);

    return Success(
      MockTestOutcome(
        mockTest: created,
        xpAwarded: input.scorePct.round() + (bossBonus ? 25 : 0),
        bossBonus: bossBonus,
      ),
    );
  }
}

void main() {
  testWidgets(
    'Mentor adds improved mock test, triggers Boss Bonus, and list updates',
    (tester) async {
      final repo = _FakeMockTestRepo([
        const MockTest(
          id: 'mock-1',
          studentId: 'stu-1',
          title: 'Baseline Mock',
          takenOn: '2026-12-01',
          scorePct: 70,
        ),
      ]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            profileRepositoryProvider.overrideWithValue(_FakeProfileRepo()),
            subjectRepositoryProvider.overrideWithValue(_FakeSubjectRepo()),
            mockTestRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const MentorStudentDetailScreen(
              studentId: 'stu-1',
              studentName: 'Abebe Kebede',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Baseline Mock'), findsOneWidget);
      expect(find.text('70%'), findsOneWidget);

      await tester.tap(find.text(AppStrings.addMockTestButton));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'Midterm Physics Mock',
      );
      await tester.enterText(find.byType(TextFormField).at(1), '85');

      await tester.tap(find.text(AppStrings.addMockTestButton).last);
      await tester.pumpAndSettle();

      expect(repo.awardedBossBonus, isTrue);
      expect(find.text('Midterm Physics Mock'), findsOneWidget);
      expect(find.text('85%'), findsOneWidget);
      expect(find.textContaining(AppStrings.bossBonusLabel), findsOneWidget);
    },
  );
}
