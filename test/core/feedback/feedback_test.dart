import 'package:final_boss/core/theme/app_theme.dart';
import 'package:final_boss/core/utils/app_feedback.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/mentor/domain/student_detail_models.dart';
import 'package:final_boss/features/profile/data/profile_repository.dart';
import 'package:final_boss/features/profile/domain/badge_item.dart';
import 'package:final_boss/features/profile/domain/quest_score.dart';
import 'package:final_boss/features/profile/presentation/profile_providers.dart';
import 'package:final_boss/features/profile/presentation/profile_screen.dart';
import 'package:final_boss/shared/widgets/streak_flame.dart';
import 'package:final_boss/shared/widgets/xp_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _EmptyProfileRepo implements ProfileRepository {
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
          total: 0,
          effort: 0,
          readiness: 0,
          consistencyPts: 0,
          streakPts: 0,
          workPts: 0,
          readinessPct: 0,
          isLocked: false,
          tip: 'Start studying!',
        ),
      );
}

void main() {
  testWidgets(
    'Sound effects default to off in ProfileScreen and persist toggle',
    (tester) async {
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            profileRepositoryProvider.overrideWithValue(_EmptyProfileRepo()),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const ProfileScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.drag(find.byType(ListView), const Offset(0, -450));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(Switch));
      await tester.pumpAndSettle();

      final toggle = tester.widget<Switch>(find.byType(Switch));
      expect(toggle.value, isFalse);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('sound_effects_enabled_v1'), isTrue);
      expect(
        AppFeedback.readSoundEnabled(tester.element(find.byType(Switch))),
        isTrue,
      );
    },
  );

  testWidgets('XpBar and StreakFlame respect system reduce-motion setting', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                XpBar(level: 4, currentXp: 500, nextLevelXp: 800),
                StreakFlame(streakDays: 7, freezes: 1),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('LVL 4'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
  });
}
