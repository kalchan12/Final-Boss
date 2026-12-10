import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_theme.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/profile/data/profile_repository.dart';
import 'package:final_boss/features/mentor/domain/student_detail_models.dart';
import 'package:final_boss/features/profile/domain/badge_item.dart';
import 'package:final_boss/features/profile/domain/quest_score.dart';
import 'package:final_boss/features/profile/presentation/badges_grid.dart';
import 'package:final_boss/features/profile/presentation/profile_providers.dart';
import 'package:final_boss/features/profile/presentation/profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeBadgesProfileRepo implements ProfileRepository {
  @override
  Future<Result<List<BadgeItem>>> fetchBadges({String? studentId}) async {
    return const Success([
      BadgeItem(
        code: 'first_blood',
        title: 'First Blood',
        description: 'Complete your first study check-in.',
        earned: true,
        earnedAt: '2026-12-08T08:00:00Z',
      ),
      BadgeItem(
        code: 'streak_7',
        title: '7-Day Flame',
        description: 'Reach a 7-day study streak.',
        earned: false,
      ),
    ]);
  }

  @override
  Future<Result<List<XpHistoryEntry>>> fetchMyXpHistory({
    int limit = 20,
  }) async => const Success([]);

  @override
  Future<Result<QuestScore>> fetchQuestScore({String? studentId}) async {
    return const Success(
      QuestScore(
        total: 50,
        effort: 25,
        readiness: 25,
        consistencyPts: 10,
        streakPts: 5,
        workPts: 10,
        readinessPct: 50,
        isLocked: false,
        tip: 'Keep going!',
      ),
    );
  }
}

void main() {
  testWidgets(
    'ProfileScreen displays BadgesGrid with earned and locked badges',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            profileRepositoryProvider.overrideWithValue(
              _FakeBadgesProfileRepo(),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const ProfileScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(BadgesGrid), findsOneWidget);
      expect(find.text(AppStrings.badgesTitle), findsOneWidget);
      expect(find.text('First Blood'), findsOneWidget);
      expect(find.text('7-Day Flame'), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
    },
  );
}
