import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_theme.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/mentor/data/mentor_dashboard_repository.dart';
import 'package:final_boss/features/mentor/domain/mentor_overview_models.dart';
import 'package:final_boss/features/mentor/presentation/mentor_dashboard_providers.dart';
import 'package:final_boss/features/mentor/presentation/mentor_dashboard_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeMentorDashboardRepository implements MentorDashboardRepository {
  _FakeMentorDashboardRepository(this.items);

  final List<MentorStudentOverview> items;

  @override
  Future<Result<List<MentorStudentOverview>>> fetchOverview() async =>
      Success(items);
}

void main() {
  testWidgets(
    'MentorDashboardScreen shows student Quest Score, streak, XP, and pending badge',
    (tester) async {
      final repo = _FakeMentorDashboardRepository(const [
        MentorStudentOverview(
          studentId: 'stu-1',
          displayName: 'Abebe Kebede',
          nickname: 'FlashAbebe',
          avatarKey: 'lion',
          questScore: 68,
          streak: 6,
          freezes: 1,
          xpThisWeek: 95,
          totalXp: 340,
          level: 3,
          pendingReviews: 2,
          lastActiveDate: '2026-12-08',
        ),
        MentorStudentOverview(
          studentId: 'stu-2',
          displayName: 'Sara T.',
          nickname: 'AceSara',
          avatarKey: 'default',
          questScore: 74,
          streak: 9,
          freezes: 1,
          xpThisWeek: 120,
          totalXp: 480,
          level: 4,
          pendingReviews: 0,
          lastActiveDate: '2026-12-08',
        ),
      ]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            mentorDashboardRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const MentorDashboardScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Abebe Kebede'), findsOneWidget);
      expect(find.text('Quest Score: 68'), findsOneWidget);
      expect(find.text('+95 XP this week'), findsOneWidget);
      expect(find.text('2 pending'), findsOneWidget);

      expect(find.text('Sara T.'), findsOneWidget);
      expect(find.text('Quest Score: 74'), findsOneWidget);
    },
  );

  testWidgets('MentorDashboardScreen shows empty state when no students exist', (
    tester,
  ) async {
    final repo = _FakeMentorDashboardRepository(const []);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          mentorDashboardRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const MentorDashboardScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.mentorDashboardEmptyTitle), findsOneWidget);
  });
}
