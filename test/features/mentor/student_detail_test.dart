import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_theme.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/mentor/data/mock_test_repository.dart';
import 'package:final_boss/features/mentor/data/student_detail_repository.dart';
import 'package:final_boss/features/mentor/domain/mock_test_models.dart';
import 'package:final_boss/features/mentor/domain/student_detail_models.dart';
import 'package:final_boss/features/mentor/presentation/mentor_student_detail_screen.dart';
import 'package:final_boss/features/mentor/presentation/mock_test_providers.dart';
import 'package:final_boss/features/mentor/presentation/student_detail_charts.dart';
import 'package:final_boss/features/profile/data/profile_repository.dart';
import 'package:final_boss/features/profile/domain/badge_item.dart';
import 'package:final_boss/features/profile/domain/quest_score.dart';
import 'package:final_boss/features/profile/presentation/profile_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeProfileRepo implements ProfileRepository {
  @override
  Future<Result<List<BadgeItem>>> fetchBadges({String? studentId}) async =>
      const Success([]);

  @override
  Future<Result<List<XpHistoryEntry>>> fetchMyXpHistory({
    int limit = 20,
  }) async => const Success([]);

  @override
  Future<Result<QuestScore>> fetchQuestScore({String? studentId}) async =>
      const Success(
        QuestScore(
          total: 80,
          effort: 40,
          readiness: 40,
          consistencyPts: 18,
          streakPts: 8,
          workPts: 14,
          readinessPct: 80,
          isLocked: false,
          tip: 'Keep going!',
        ),
      );
}

class _FakeMockRepo implements MockTestRepository {
  @override
  Future<Result<MockTestOutcome>> addMockTest(AddMockTestInput input) async =>
      throw UnimplementedError();

  @override
  Future<Result<List<MockTest>>> fetchMockTests(String studentId) async =>
      const Success([
        MockTest(
          id: 'm2',
          studentId: 'stu-1',
          title: 'Mock #2',
          takenOn: '2026-12-08',
          scorePct: 84,
        ),
        MockTest(
          id: 'm1',
          studentId: 'stu-1',
          title: 'Mock #1',
          takenOn: '2026-12-01',
          scorePct: 70,
        ),
      ]);
}

class _FakeDetailRepo implements StudentDetailRepository {
  double? savedBaseline;
  int? savedWeeklyTarget;
  double? savedFinalExamScore;

  @override
  Future<Result<StudentDetailData>> fetchDetail(String studentId) async {
    return const Success(
      StudentDetailData(
        adherence14d: [
          AdherenceDay(date: '2026-12-07', planned: 2, done: 2),
          AdherenceDay(date: '2026-12-08', planned: 2, done: 1),
        ],
        xpHistory: [
          XpHistoryEntry(amount: 25, reason: 'checkin', localDay: '2026-12-08'),
        ],
        upcomingBlocks: [
          UpcomingBlock(
            id: 'blk-1',
            title: 'Chemistry Revision',
            plannedDate: '2026-12-09',
            startTime: '16:00:00',
            durationMin: 45,
          ),
        ],
        settings: StudentDetailSettings(
          examDate: '2027-01-27',
          weeklySubmissionTarget: 3,
          baselineReadiness: 65,
        ),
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
  }) async {
    savedBaseline = baselineReadiness;
    savedWeeklyTarget = weeklySubmissionTarget;
    savedFinalExamScore = finalExamScore;
    return const Success(null);
  }
}

void main() {
  testWidgets(
    'MentorStudentDetailScreen renders heatmap, mock chart, XP history, and saves settings',
    (tester) async {
      final detailRepo = _FakeDetailRepo();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            profileRepositoryProvider.overrideWithValue(_FakeProfileRepo()),
            mockTestRepositoryProvider.overrideWithValue(_FakeMockRepo()),
            studentDetailRepositoryProvider.overrideWithValue(detailRepo),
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

      expect(find.byType(AdherenceHeatmapCard), findsOneWidget);
      expect(find.text(AppStrings.adherence14Title), findsOneWidget);

      await tester.drag(find.byType(ListView), const Offset(0, -350));
      await tester.pumpAndSettle();
      expect(find.byType(MockScoreChartCard), findsOneWidget);
      expect(find.text('Mock #2'), findsOneWidget);

      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(find.text('Chemistry Revision'), findsOneWidget);
      expect(find.text('+25 XP'), findsOneWidget);

      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, '72');
      await tester.tap(find.text(AppStrings.saveSettingsButton));
      await tester.pumpAndSettle();

      expect(detailRepo.savedBaseline, 72);
    },
  );
}
