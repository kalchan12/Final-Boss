import 'dart:async';

import 'package:final_boss/app.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/data/auth_repository.dart';
import 'package:final_boss/features/auth/domain/user_profile.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/home/data/home_repository.dart';
import 'package:final_boss/features/home/domain/home_summary.dart';
import 'package:final_boss/features/home/presentation/home_providers.dart';
import 'package:final_boss/shared/widgets/offline_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeStudentAuthRepository implements AuthRepository {
  final _controller = StreamController<bool>.broadcast();

  @override
  Stream<bool> get onAuthStateChanged => _controller.stream;

  @override
  Future<Result<UserProfile?>> loadCurrentProfile() async {
    return const Success(
      UserProfile(
        id: 'student-1',
        role: AppRole.student,
        displayName: 'Abebe',
        nickname: 'FlashAbebe',
        avatarKey: 'lion',
        mentorId: 'mentor-1',
        timezone: 'Africa/Addis_Ababa',
      ),
    );
  }

  @override
  Future<Result<UserProfile>> signIn({
    required String email,
    required String password,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<Result<void>> signOut() async => const Success(null);

  void dispose() => _controller.close();
}

class _FakeHomeRepository implements HomeRepository {
  _FakeHomeRepository({
    this.cached,
    required this.remoteResult,
  });

  final HomeSummary? cached;
  final Result<HomeSummary> remoteResult;

  @override
  Future<HomeSummary?> readCachedSummary(String userId) async => cached;

  @override
  Future<Result<HomeSummary>> fetchHomeSummary(String userId) async =>
      remoteResult;
}

const _sampleSummary = HomeSummary(
  nickname: 'FlashAbebe',
  avatarKey: 'lion',
  totalXp: 240,
  level: 3,
  levelStartXp: 200,
  nextLevelXp: 450,
  streak: 6,
  longestStreak: 6,
  freezes: 1,
  daysUntilExam: 42,
  todayBlocks: [
    TodayStudyBlock(
      id: 'blk-1',
      title: 'Optics Review',
      plannedDate: '2026-12-08',
      startTime: '16:00:00',
      durationMin: 45,
      subjectId: 'sub-phy',
      subjectName: 'Physics',
      subjectColorHex: '#FFC845',
      subjectIconKey: 'science',
      checkInStatus: 'pending',
    ),
    TodayStudyBlock(
      id: 'blk-2',
      title: 'Grammar Drills',
      plannedDate: '2026-12-08',
      startTime: '18:00:00',
      durationMin: 30,
      subjectId: 'sub-eng',
      subjectName: 'English',
      subjectColorHex: '#38BDF8',
      subjectIconKey: 'language',
      checkInStatus: 'done',
      xpAwarded: 15,
    ),
  ],
);

void main() {
  test('HomeSummary serializes to and from JSON cleanly', () {
    final roundTrip = HomeSummary.fromJson(_sampleSummary.toJson());
    expect(roundTrip.nickname, 'FlashAbebe');
    expect(roundTrip.level, 3);
    expect(roundTrip.todayBlocks.length, 2);
    expect(roundTrip.todayBlocks[1].isDone, isTrue);
  });

  testWidgets('Home HUD renders level, XP, streak, countdown, and blocks', (
    tester,
  ) async {
    final authRepo = _FakeStudentAuthRepository();
    final homeRepo = _FakeHomeRepository(
      remoteResult: const Success(_sampleSummary),
    );
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          homeRepositoryProvider.overrideWithValue(homeRepo),
        ],
        child: const FinalBossApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Final Boss'), findsOneWidget);
    expect(find.text('FlashAbebe'), findsOneWidget);
    expect(find.text('LVL 3'), findsOneWidget);
    expect(find.text('240 / 450 XP'), findsOneWidget);
    expect(find.text('6'), findsOneWidget);
    expect(find.text('1 freezes'), findsOneWidget);
    expect(find.textContaining('42 days'), findsOneWidget);
    expect(find.text('Optics Review'), findsOneWidget);
    expect(find.text(AppStrings.startBlockButton), findsOneWidget);
    expect(find.text('+15 XP'), findsOneWidget);
  });

  testWidgets('Home HUD shows cached summary + OfflineBanner when offline', (
    tester,
  ) async {
    final authRepo = _FakeStudentAuthRepository();
    final homeRepo = _FakeHomeRepository(
      cached: _sampleSummary,
      remoteResult: const Failure(AppStrings.networkOfflineError),
    );
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          homeRepositoryProvider.overrideWithValue(homeRepo),
        ],
        child: const FinalBossApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(OfflineBanner), findsOneWidget);
    expect(find.text('Optics Review'), findsOneWidget);

    final startButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, AppStrings.startBlockButton),
    );
    expect(startButton.onPressed, isNull);
  });

  testWidgets('Home HUD activates Final Sprint mode when <= 14 days to exam', (
    tester,
  ) async {
    final authRepo = _FakeStudentAuthRepository();
    final sprintSummary = HomeSummary(
      nickname: 'FlashAbebe',
      avatarKey: 'lion',
      totalXp: 240,
      level: 3,
      levelStartXp: 200,
      nextLevelXp: 450,
      streak: 6,
      longestStreak: 6,
      freezes: 1,
      daysUntilExam: 10,
      isFinalSprint: true,
      dailyTargetBlocks: 3,
      todayDoneBlocks: 1,
      todayBlocks: _sampleSummary.todayBlocks,
    );
    final homeRepo = _FakeHomeRepository(
      remoteResult: Success(sprintSummary),
    );
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          homeRepositoryProvider.overrideWithValue(homeRepo),
        ],
        child: const FinalBossApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('${AppStrings.finalSprintBadge} · 10 days'), findsOneWidget);
    expect(find.text(AppStrings.finalSprintTitle), findsOneWidget);
    expect(find.text('Daily target: 1 / 3'), findsOneWidget);
  });
}
