import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_theme.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/home/domain/home_summary.dart';
import 'package:final_boss/features/mentor/domain/student_detail_models.dart';
import 'package:final_boss/features/profile/data/profile_repository.dart';
import 'package:final_boss/features/profile/domain/badge_item.dart';
import 'package:final_boss/features/profile/domain/quest_score.dart';
import 'package:final_boss/features/profile/presentation/profile_providers.dart';
import 'package:final_boss/features/profile/presentation/profile_screen.dart';
import 'package:final_boss/shared/widgets/weekly_goal_card.dart';
import 'package:final_boss/shared/widgets/xp_history_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _HistoryProfileRepo implements ProfileRepository {
  @override
  Future<Result<List<BadgeItem>>> fetchBadges({String? studentId}) async =>
      const Success([]);

  @override
  Future<Result<QuestScore>> fetchQuestScore({String? studentId}) async =>
      const Success(
        QuestScore(
          total: 70,
          effort: 35,
          readiness: 35,
          consistencyPts: 14,
          streakPts: 9,
          workPts: 12,
          readinessPct: 70,
          isLocked: false,
          tip: 'Keep going!',
        ),
      );

  @override
  Future<Result<List<XpHistoryEntry>>> fetchMyXpHistory({
    int limit = 20,
  }) async => const Success([
    XpHistoryEntry(
      amount: 25,
      reason: 'Study check-in: Math',
      localDay: '2026-12-10',
    ),
    XpHistoryEntry(
      amount: 30,
      reason: 'Worksheet approved (+10 bonus)',
      localDay: '2026-12-09',
    ),
  ]);
}

void main() {
  test('HomeSummary parses weekly submission goal with safe defaults', () {
    final fallback = HomeSummary.fromJson(const {'nickname': 'Student'});
    expect(fallback.weeklySubmissionTarget, 3);
    expect(fallback.weeklyApprovedSubmissions, 0);

    final parsed = HomeSummary.fromJson(const {
      'nickname': 'Student',
      'weekly_submission_target': 4,
      'weekly_approved_submissions': 2,
    });
    expect(parsed.weeklySubmissionTarget, 4);
    expect(parsed.weeklyApprovedSubmissions, 2);
  });

  testWidgets('WeeklyGoalCard shows remaining and completed states cleanly', (
    tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: Column(
            children: [
              WeeklyGoalCard(
                approved: 2,
                target: 3,
                onUploadTap: () => tapped = true,
              ),
              const WeeklyGoalCard(approved: 3, target: 3),
            ],
          ),
        ),
      ),
    );

    expect(find.text('2 / 3'), findsOneWidget);
    expect(find.text('3 / 3'), findsOneWidget);
    expect(find.text(AppStrings.weeklyGoalCompleted), findsOneWidget);

    await tester.tap(find.text(AppStrings.uploadWorkFab));
    expect(tapped, isTrue);
  });

  testWidgets('ProfileScreen renders student XpHistoryCard entries', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileRepositoryProvider.overrideWithValue(_HistoryProfileRepo()),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const ProfileScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.byType(XpHistoryCard), 200);
    await tester.pumpAndSettle();

    expect(find.byType(XpHistoryCard), findsOneWidget);
    expect(find.text('Study check-in: Math · 2026-12-10'), findsOneWidget);
    expect(find.text('+25 XP'), findsOneWidget);
    expect(find.text('+30 XP'), findsOneWidget);
  });
}
