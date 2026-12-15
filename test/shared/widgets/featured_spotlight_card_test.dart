import 'dart:async';

import 'package:final_boss/core/theme/app_theme.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/data/auth_repository.dart';
import 'package:final_boss/features/auth/domain/user_profile.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/home/data/home_repository.dart';
import 'package:final_boss/features/home/domain/home_summary.dart';
import 'package:final_boss/features/home/presentation/featured_home_carousel.dart';
import 'package:final_boss/features/home/presentation/home_providers.dart';
import 'package:final_boss/features/home/presentation/student_home_screen.dart';
import 'package:final_boss/shared/widgets/featured_spotlight_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestAuthRepo implements AuthRepository {
  final _ctrl = StreamController<bool>.broadcast();
  @override
  Stream<bool> get onAuthStateChanged => _ctrl.stream;
  @override
  Future<Result<UserProfile?>> loadCurrentProfile() async => const Success(
        UserProfile(
          id: 'stu-1',
          role: AppRole.student,
          displayName: 'Abebe',
          nickname: 'FlashAbebe',
          avatarKey: 'lion',
          mentorId: 'm1',
          timezone: 'Africa/Addis_Ababa',
        ),
      );
  @override
  Future<Result<UserProfile>> signIn({required String email, required String password}) async => throw UnimplementedError();
  @override
  Future<Result<void>> signOut() async => const Success(null);
  void dispose() => _ctrl.close();
}

class _TestHomeRepo implements HomeRepository {
  @override
  Future<HomeSummary?> readCachedSummary(String userId) async => null;
  @override
  Future<Result<HomeSummary>> fetchHomeSummary(String userId) async => const Success(
        HomeSummary(
          nickname: 'FlashAbebe',
          avatarKey: 'lion',
          totalXp: 320,
          level: 3,
          levelStartXp: 200,
          nextLevelXp: 450,
          streak: 9,
          longestStreak: 12,
          freezes: 2,
          daysUntilExam: 18,
          isFinalSprint: true,
          dailyTargetBlocks: 3,
          todayDoneBlocks: 1,
          doubleXpActive: true,
          todayBlocks: [
            TodayStudyBlock(
              id: 'blk-1',
              title: 'Electromagnetism Problem Set Review',
              plannedDate: '2026-12-08',
              startTime: '16:00:00',
              durationMin: 45,
              subjectId: 'sub-phy',
              subjectName: 'Physics',
              subjectColorHex: '#FFC845',
              subjectIconKey: 'science',
              checkInStatus: 'pending',
            ),
          ],
        ),
      );
}

void main() {
  testWidgets(
    'StudentHomeScreen renders hero spotlight, player banner, and double-XP badge without overflow at 360x640 1.3x',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final auth = _TestAuthRepo();
      addTearDown(auth.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(auth),
            homeRepositoryProvider.overrideWithValue(_TestHomeRepo()),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const StudentHomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('FlashAbebe'), findsOneWidget);
      expect(find.text('Apprentice'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'FeaturedHomeCarousel fits 360px at 1.3x font scale',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: FeaturedHomeCarousel(
                summary: const HomeSummary(
                  nickname: 'FlashAbebe',
                  avatarKey: 'lion',
                  totalXp: 320,
                  level: 3,
                  levelStartXp: 200,
                  nextLevelXp: 450,
                  streak: 9,
                  longestStreak: 12,
                  freezes: 2,
                  daysUntilExam: 18,
                  isFinalSprint: true,
                  dailyTargetBlocks: 3,
                  todayDoneBlocks: 1,
                  doubleXpActive: true,
                  todayBlocks: [],
                ),
                onArenaTap: () {},
                onPlanTap: () {},
                onPracticeTap: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'FeaturedSpotlightCard, MetricRing, SpotlightTagPill, and SpotlightCtaPill render across all 3 themes',
    (tester) async {
      var tapped = false;

      for (final theme in [
        AppTheme.darkTheme,
        AppTheme.lightTheme,
        AppTheme.pinkishTheme,
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: FeaturedSpotlightCard(
                  accent: Colors.amber,
                  watermarkIcon: Icons.emoji_events_rounded,
                  onTap: () => tapped = true,
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          SpotlightTagPill(
                            label: 'WEEKLY POT',
                            accent: Colors.amber,
                            icon: Icons.bolt_rounded,
                          ),
                          Spacer(),
                          SpotlightCtaPill(
                            label: 'Leaderboard',
                            accent: Colors.amber,
                          ),
                        ],
                      ),
                      SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '200 Birr',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                          MetricRing(
                            progress: 0.75,
                            color: Colors.amber,
                            centerLabel: '75',
                            subLabel: 'score',
                            labelColor: FeaturedSpotlightCard.spotlightInk,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('WEEKLY POT'), findsOneWidget);
        expect(find.text('200 Birr'), findsOneWidget);
        expect(find.text('75'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      await tester.tap(find.byType(FeaturedSpotlightCard));
      await tester.pump();
      expect(tapped, isTrue);
    },
  );
}
