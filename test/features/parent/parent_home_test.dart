import 'dart:async';

import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_theme.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/data/auth_repository.dart';
import 'package:final_boss/features/auth/domain/user_profile.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/parent/data/parent_repository.dart';
import 'package:final_boss/features/parent/domain/parent_overview.dart';
import 'package:final_boss/features/parent/presentation/parent_home_screen.dart';
import 'package:final_boss/features/parent/presentation/parent_providers.dart';
import 'package:final_boss/features/profile/domain/quest_score.dart';
import 'package:final_boss/shared/widgets/theme_selector_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ParentFakeAuthRepo implements AuthRepository {
  _ParentFakeAuthRepo(this.current);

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
  }) async => Success(current!);

  @override
  Future<Result<void>> signOut() async {
    current = null;
    _ctrl.add(false);
    return const Success(null);
  }

  void dispose() => _ctrl.close();
}

class _FakeParentRepo implements ParentRepository, ParentLinkRepository {
  _FakeParentRepo(this._authRepo);

  final _ParentFakeAuthRepo _authRepo;
  String? linkedNickname;

  @override
  Future<Result<ParentOverview>> fetchOverview() async {
    final studentId = _authRepo.current?.linkedStudentId;
    if (studentId == null || studentId.isEmpty) {
      return const Success(ParentOverview.unlinked());
    }

    return const Success(
      ParentOverview(
        studentId: 'stu-1',
        studentDisplayName: 'Abebe Tadesse',
        studentNickname: 'abebe_study',
        avatarKey: 'lion',
        mentorDisplayName: 'Dawit Bekele',
        mentorNickname: 'dawit_mentor',
        totalXp: 420,
        level: 4,
        levelStartXp: 300,
        nextLevelXp: 500,
        streak: 6,
        longestStreak: 10,
        freezes: 1,
        daysUntilExam: 25,
        todayPlannedBlocks: 3,
        todayDoneBlocks: 2,
        weeklySubmissionTarget: 3,
        weeklyApprovedSubmissions: 2,
        questScore: QuestScore(
          total: 84,
          effort: 42,
          readiness: 42,
          consistencyPts: 16,
          streakPts: 14,
          workPts: 12,
          readinessPct: 84,
          isLocked: false,
          tip: 'Steady weekly rhythm!',
        ),
        adherenceLast14: [],
        recentMockTests: [],
      ),
    );
  }

  @override
  Future<Result<UserProfile>> linkStudentByNickname(
    String studentNickname,
  ) async {
    final clean = studentNickname.trim();
    linkedNickname = clean;
    final updated = UserProfile(
      id: _authRepo.current!.id,
      role: AppRole.parent,
      displayName: _authRepo.current!.displayName,
      nickname: _authRepo.current!.nickname,
      avatarKey: _authRepo.current!.avatarKey,
      mentorId: null,
      linkedStudentId: 'stu-1',
      timezone: 'Africa/Addis_Ababa',
    );
    _authRepo.current = updated;
    return Success(updated);
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'ParentHomeScreen recovers from unlinked state via student nickname and opens Theme sheet',
    (tester) async {
      final authRepo = _ParentFakeAuthRepo(
        const UserProfile(
          id: 'par-1',
          role: AppRole.parent,
          displayName: 'Almaz Tadesse',
          nickname: 'almaz_parent',
          avatarKey: 'owl',
          mentorId: null,
          linkedStudentId: null,
          timezone: 'Africa/Addis_Ababa',
        ),
      );
      final parentRepo = _FakeParentRepo(authRepo);
      addTearDown(authRepo.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(authRepo),
            parentRepositoryProvider.overrideWithValue(parentRepo),
          ],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const ParentHomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Starts on inline unlinked recovery card.
      expect(find.text(AppStrings.parentLinkTitle), findsOneWidget);
      expect(find.text(AppStrings.parentLinkButton), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'abebe_study');
      await tester.tap(find.text(AppStrings.parentLinkButton));
      await tester.pumpAndSettle();

      // Linked overview now renders student, mentor attribution, and blocks.
      expect(parentRepo.linkedNickname, 'abebe_study');
      expect(find.text('Abebe Tadesse'), findsOneWidget);
      expect(
        find.textContaining('${AppStrings.parentMentorPrefix}Dawit Bekele'),
        findsOneWidget,
      );
      expect(
        find.textContaining('${AppStrings.parentTodayBlocksLabel}: 2/3'),
        findsOneWidget,
      );

      // Theme palette action opens bottom sheet with ThemeSelectorCard.
      await tester.tap(find.byIcon(Icons.palette_outlined));
      await tester.pumpAndSettle();
      expect(find.byType(ThemeSelectorCard), findsOneWidget);
    },
  );
}
