import 'package:final_boss/core/demo/demo_store.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_theme.dart';
import 'package:final_boss/core/utils/date_helpers.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/checkin/data/checkin_repository.dart';
import 'package:final_boss/features/checkin/domain/checkin_models.dart';
import 'package:final_boss/features/checkin/presentation/checkin_providers.dart';
import 'package:final_boss/features/checkin/presentation/study_session_screen.dart';
import 'package:final_boss/features/plan/data/plan_repository.dart';
import 'package:final_boss/features/plan/domain/study_block.dart';
import 'package:final_boss/shared/widgets/reward_popup.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _ResyncFakeCheckInRepository implements CheckInRepository {
  int startCalls = 0;

  @override
  Future<Result<CheckInSession>> startCheckIn(String blockId) async {
    startCalls++;
    final now = DateTime.now().toUtc();
    // Initial load: 40% elapsed; second call (on resume): 85% elapsed.
    final elapsedSec = startCalls == 1 ? 600 : 1275;
    return Success(
      CheckInSession(
        id: 'ci-resync',
        blockId: blockId,
        startedAt: now.subtract(Duration(seconds: elapsedSec)),
        serverNow: now,
        durationMin: 25,
        status: 'started',
      ),
    );
  }

  @override
  Future<Result<CheckInCompletionSummary>> completeCheckIn(
    String blockId,
  ) async {
    return const Success(
      CheckInCompletionSummary(
        xpGained: 25,
        blockXp: 25,
        streakXp: 0,
        totalXp: 125,
        level: 2,
        levelUp: false,
        streak: 3,
        freezes: 1,
        freezeEarned: false,
        actualMinutes: 21,
        actualSeconds: 1275,
      ),
    );
  }
}

void main() {
  final createdIds = <String>[];
  late int savedXp;
  late int savedHistoryLen;

  setUp(() {
    final store = DemoStore.instance;
    savedXp = store.studentXp;
    savedHistoryLen = store.xpHistory.length;
  });

  tearDown(() {
    final store = DemoStore.instance;
    store.blocks.removeWhere((b) => createdIds.contains(b.id));
    for (final id in createdIds) {
      store.startedCheckInAt.remove(id);
      store.completedBlockIds.remove(id);
      store.actualCheckInSeconds.remove(id);
      store.awardedCheckInXp.remove(id);
    }
    createdIds.clear();
    store.studentXp = savedXp;
    while (store.xpHistory.length > savedHistoryLen) {
      store.xpHistory.removeAt(0);
    }
  });

  group('DemoStore check-in & planner business logic guards', () {
    test(
      'startDemoCheckIn starts at ~0s and UnconfiguredCheckInRepository blocks immediate finish',
      () async {
        final store = DemoStore.instance;
        final today = DateHelpers.dateOnly(DateTime.now());
        final [block] = store.createDemoBlocks(
          StudyBlockDraft(
            title: 'Zero Cheat Guard Test',
            plannedDate: today,
            startTime: '14:00:00',
            durationMin: 30,
          ),
        );
        createdIds.add(block.id);

        const repo = UnconfiguredCheckInRepository();
        final started = await repo.startCheckIn(block.id);
        expect(started, isA<Success<CheckInSession>>());
        final session = (started as Success<CheckInSession>).data;
        expect(
          session.serverNow.difference(session.startedAt).inSeconds,
          lessThan(5),
        );

        final earlyComplete = await repo.completeCheckIn(block.id);
        expect(earlyComplete, isA<Failure<CheckInCompletionSummary>>());
      },
    );

    test(
      'completeDemoCheckIn captures actualMinutes capped at durationMin, blocks duplicates, and caps daily XP at 3 blocks',
      () {
        final store = DemoStore.instance;
        final futureDay = DateHelpers.dateOnly(
          DateTime.now(),
        ).add(const Duration(days: 3));
        final testBlocks = <StudyBlock>[];
        for (var i = 0; i < 4; i++) {
          final [blk] = store.createDemoBlocks(
            StudyBlockDraft(
              title: 'Block $i',
              plannedDate: futureDay,
              startTime: '${10 + i}:00:00',
              durationMin: 25,
            ),
          );
          createdIds.add(blk.id);
          testBlocks.add(blk);
        }

        // First block: started 40 min ago (> 25 min planned), capped at 25 min.
        store.startedCheckInAt[testBlocks[0].id] = DateTime.now()
            .toUtc()
            .subtract(const Duration(minutes: 40));
        final first = store.completeDemoCheckIn(testBlocks[0].id);
        expect(first.xpGained, 25);
        expect(first.actualMinutes, 25);
        expect(first.actualSeconds, 25 * 60);

        // Duplicate completion throws StateError.
        expect(
          () => store.completeDemoCheckIn(testBlocks[0].id),
          throwsStateError,
        );

        // Blocks 2 and 3 earn 25 XP each; block 4 earns 0 XP (daily 3-block cap).
        for (var i = 1; i < 4; i++) {
          store.startedCheckInAt[testBlocks[i].id] = DateTime.now()
              .toUtc()
              .subtract(const Duration(minutes: 21));
          final summary = store.completeDemoCheckIn(testBlocks[i].id);
          expect(summary.actualMinutes, 21);
          expect(summary.xpGained, i < 3 ? 25 : 0);
        }
      },
    );

    test(
      'DemoStore & UnconfiguredPlanRepository reject past creates and edits/deletes after check-in starts',
      () async {
        final store = DemoStore.instance;
        final today = DateHelpers.dateOnly(DateTime.now());
        final yesterday = today.subtract(const Duration(days: 1));
        const planRepo = UnconfiguredPlanRepository();

        final pastCreate = await planRepo.createBlock(
          StudyBlockDraft(
            title: 'Past Block',
            plannedDate: yesterday,
            startTime: '09:00:00',
            durationMin: 30,
          ),
        );
        expect(pastCreate, isA<Failure<List<StudyBlock>>>());

        final [block] = store.createDemoBlocks(
          StudyBlockDraft(
            title: 'Locked After Start',
            plannedDate: today,
            startTime: '15:00:00',
            durationMin: 30,
          ),
        );
        createdIds.add(block.id);

        // Before start, update works.
        final updated = await planRepo.updateBlock(
          blockId: block.id,
          draft: StudyBlockDraft(
            title: 'Renamed Before Start',
            plannedDate: today,
            startTime: '15:30:00',
            durationMin: 45,
          ),
        );
        expect(updated, isA<Success<StudyBlock>>());

        // Start check-in: home summary sees 'started' and edits/deletes are locked.
        store.startDemoCheckIn(block.id);
        final todaySummary = store
            .buildHomeSummary()
            .todayBlocks
            .firstWhere((b) => b.id == block.id);
        expect(todaySummary.isStarted, isTrue);

        final lockedEdit = await planRepo.updateBlock(
          blockId: block.id,
          draft: StudyBlockDraft(
            title: 'Shrink To 5 Min Cheat',
            plannedDate: today,
            startTime: '15:30:00',
            durationMin: 5,
          ),
        );
        expect(lockedEdit, isA<Failure<StudyBlock>>());

        final lockedDelete = await planRepo.deleteBlock(block.id);
        expect(lockedDelete, isA<Failure<void>>());
      },
    );

    testWidgets(
      'StudySessionScreen resyncs monotonic clock on resume and RewardPopup shows actual studied minutes',
      (tester) async {
        final repo = _ResyncFakeCheckInRepository();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [checkInRepositoryProvider.overrideWithValue(repo)],
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const StudySessionScreen(
                args: StudySessionArgs(
                  blockId: 'blk-sync',
                  title: 'Monotonic Sync Check',
                  durationMin: 25,
                ),
              ),
            ),
          ),
        );

        await tester.pump();
        await tester.pump();

        // Initially 40% elapsed -> Done button is still disabled.
        var doneButton = tester.widget<ElevatedButton>(
          find.byType(ElevatedButton),
        );
        expect(doneButton.onPressed, isNull);

        // Simulate app lifecycle resume -> triggers server resync (now at 85%).
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pump();
        await tester.pump();

        expect(repo.startCalls, 2);
        doneButton = tester.widget<ElevatedButton>(
          find.byType(ElevatedButton),
        );
        expect(doneButton.onPressed, isNotNull);

        await tester.tap(find.text(AppStrings.sessionDoneButton));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 700));

        expect(find.byType(RewardPopup), findsOneWidget);
        expect(find.text('Studied 21 min'), findsOneWidget);
      },
    );
  });
}
