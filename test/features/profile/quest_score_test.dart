import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_theme.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/mentor/domain/student_detail_models.dart';
import 'package:final_boss/features/profile/data/profile_repository.dart';
import 'package:final_boss/features/profile/domain/badge_item.dart';
import 'package:final_boss/features/profile/domain/quest_score.dart';
import 'package:final_boss/features/profile/presentation/profile_providers.dart';
import 'package:final_boss/features/profile/presentation/profile_screen.dart';
import 'package:final_boss/shared/widgets/quest_score_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeProfileRepository implements ProfileRepository {
  _FakeProfileRepository(this.score);

  final QuestScore score;

  @override
  Future<Result<QuestScore>> fetchQuestScore({String? studentId}) async =>
      Success(score);

  @override
  Future<Result<List<BadgeItem>>> fetchBadges({String? studentId}) async =>
      const Success([]);

  @override
  Future<Result<List<XpHistoryEntry>>> fetchMyXpHistory({
    int limit = 20,
  }) async => const Success([]);
}

void main() {
  test('QuestScore parses Effort, Readiness, and tip line from JSON', () {
    final score = QuestScore.fromJson(const {
      'total': 78,
      'effort': 38.5,
      'readiness': 39.5,
      'consistency_pts': 16,
      'streak_pts': 7.5,
      'work_pts': 15,
      'readiness_pct': 79,
      'is_locked': false,
      'tip': 'Upload 1 solved worksheet to raise your Work score.',
    });

    expect(score.total, 78);
    expect(score.effort, 38.5);
    expect(score.readiness, 39.5);
    expect(score.isLocked, isFalse);
    expect(score.tip, contains('Work score'));
  });

  testWidgets('ProfileScreen displays QuestScoreCard ring and tip line', (
    tester,
  ) async {
    const score = QuestScore(
      total: 72,
      effort: 34.0,
      readiness: 38.0,
      consistencyPts: 14.0,
      streakPts: 6.0,
      workPts: 14.0,
      readinessPct: 76.0,
      isLocked: false,
      tip: 'Finish 2 more planned blocks this week to gain about 3 points.',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileRepositoryProvider.overrideWithValue(
            _FakeProfileRepository(score),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const ProfileScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(QuestScoreCard), findsOneWidget);
    expect(find.text('72'), findsOneWidget);
    expect(find.text(AppStrings.effortLabel), findsOneWidget);
    expect(find.text(AppStrings.readinessLabel), findsOneWidget);
    expect(
      find.text(
        'Finish 2 more planned blocks this week to gain about 3 points.',
      ),
      findsOneWidget,
    );
  });
}
