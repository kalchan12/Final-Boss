import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_theme.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/checkin/data/checkin_repository.dart';
import 'package:final_boss/features/checkin/domain/checkin_models.dart';
import 'package:final_boss/features/checkin/presentation/checkin_providers.dart';
import 'package:final_boss/features/checkin/presentation/study_session_screen.dart';
import 'package:final_boss/shared/widgets/reward_popup.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeCheckInRepository implements CheckInRepository {
  _FakeCheckInRepository({
    required this.elapsedFraction,
  });

  final double elapsedFraction;
  bool completeCalled = false;

  @override
  Future<Result<CheckInSession>> startCheckIn(String blockId) async {
    final now = DateTime.now().toUtc();
    const durationMin = 25;
    final elapsedSec = (durationMin * 60 * elapsedFraction).round();

    return Success(
      CheckInSession(
        id: 'ci-1',
        blockId: blockId,
        startedAt: now.subtract(Duration(seconds: elapsedSec)),
        serverNow: now,
        durationMin: durationMin,
        status: 'started',
      ),
    );
  }

  @override
  Future<Result<CheckInCompletionSummary>> completeCheckIn(
    String blockId,
  ) async {
    completeCalled = true;
    return const Success(
      CheckInCompletionSummary(
        xpGained: 25,
        blockXp: 15,
        streakXp: 10,
        totalXp: 75,
        level: 2,
        levelUp: true,
        streak: 5,
        freezes: 1,
        freezeEarned: true,
      ),
    );
  }
}

void main() {
  testWidgets('StudySessionScreen disables Done before 80% elapsed', (
    tester,
  ) async {
    final repo = _FakeCheckInRepository(elapsedFraction: 0.40);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [checkInRepositoryProvider.overrideWithValue(repo)],
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          home: const StudySessionScreen(
            args: StudySessionArgs(
              blockId: 'blk-1',
              title: 'Physics Problems',
              durationMin: 25,
              subjectName: 'Physics',
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Physics'), findsOneWidget);
    expect(find.text('Physics Problems'), findsOneWidget);
    expect(find.textContaining('80% rule'), findsOneWidget);

    final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(button.onPressed, isNull);
  });

  testWidgets(
    'StudySessionScreen unlocks Done at >= 80% and displays RewardPopup',
    (tester) async {
      final repo = _FakeCheckInRepository(elapsedFraction: 0.85);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [checkInRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            home: const StudySessionScreen(
              args: StudySessionArgs(
                blockId: 'blk-1',
                title: 'Math Practice',
                durationMin: 25,
                subjectName: 'Math',
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
      expect(button.onPressed, isNotNull);

      await tester.tap(find.text(AppStrings.sessionDoneButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      expect(repo.completeCalled, isTrue);
      expect(find.byType(RewardPopup), findsOneWidget);
      expect(find.text('+25 XP'), findsOneWidget);
      expect(find.text(AppStrings.freezeEarnedNotice), findsOneWidget);
    },
  );
}
