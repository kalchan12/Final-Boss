import 'package:final_boss/core/router/app_router.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/arena/presentation/arena_providers.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/checkin/domain/checkin_models.dart';
import 'package:final_boss/features/checkin/presentation/study_session_screen.dart';
import 'package:final_boss/features/home/domain/home_summary.dart';
import 'package:final_boss/features/home/presentation/home_providers.dart';
import 'package:final_boss/features/profile/presentation/profile_providers.dart';
import 'package:final_boss/features/quests/data/quests_repository.dart';
import 'package:final_boss/features/quests/presentation/mystery_chest_card.dart';
import 'package:final_boss/features/submissions/data/upload_queue.dart';
import 'package:final_boss/features/submissions/presentation/submissions_providers.dart';
import 'package:final_boss/shared/widgets/big_button.dart';
import 'package:final_boss/shared/widgets/countdown_pill.dart';
import 'package:final_boss/shared/widgets/empty_state.dart';
import 'package:final_boss/shared/widgets/error_state.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/offline_banner.dart';
import 'package:final_boss/shared/widgets/quest_tile.dart';
import 'package:final_boss/shared/widgets/responsive_layout.dart';
import 'package:final_boss/shared/widgets/reward_popup.dart';
import 'package:final_boss/shared/widgets/skeleton_box.dart';
import 'package:final_boss/shared/widgets/streak_flame.dart';
import 'package:final_boss/shared/widgets/weekly_goal_card.dart';
import 'package:final_boss/shared/widgets/xp_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Student Home HUD: cache-first XP, streak, exam countdown, and today's blocks.
class StudentHomeScreen extends ConsumerStatefulWidget {
  const StudentHomeScreen({super.key});

  @override
  ConsumerState<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends ConsumerState<StudentHomeScreen> {
  bool _isOpeningChest = false;
  bool _isRetryingQueue = false;

  Future<void> _retryQueuedUploads() async {
    if (_isRetryingQueue) return;
    setState(() => _isRetryingQueue = true);
    try {
      final uploaded = await ref.read(uploadQueueProvider.notifier).retryAll();
      if (!mounted) return;
      if (uploaded > 0) {
        await ref.read(homeControllerProvider.notifier).refresh();
        if (!mounted) return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            uploaded > 0
                ? '$uploaded ${AppStrings.queuedUploadedSuffix}'
                : AppStrings.queuedRetryFailed,
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isRetryingQueue = false);
      }
    }
  }

  Future<void> _startBlock(TodayStudyBlock block) async {
    final completed = await context.push<bool>(
      AppRoutes.studentSession,
      extra: StudySessionArgs(
        blockId: block.id,
        title: block.title,
        durationMin: block.durationMin,
        subjectName: block.subjectName,
        accentColor: block.accentColor,
      ),
    );
    if (completed == true && mounted) {
      await ref.read(homeControllerProvider.notifier).refresh();
    }
  }

  Future<void> _openDailyChest(HomeSummary summary) async {
    if (_isOpeningChest) return;
    setState(() => _isOpeningChest = true);

    try {
      final res = await ref.read(questsRepositoryProvider).openDailyChest();
      if (!mounted) return;
      switch (res) {
        case Success(:final data):
          await RewardPopup.show(
            context,
            CheckInCompletionSummary(
              xpGained: data.xpGained,
              blockXp: data.xpGained,
              streakXp: 0,
              totalXp: data.totalXp,
              level: data.level,
              levelUp: data.levelUp,
              streak: summary.streak,
              freezes: summary.freezes,
              freezeEarned: false,
            ),
          );
          if (!mounted) return;
          ref.invalidate(questScoreProvider);
          ref.invalidate(studentBadgesProvider);
          ref.invalidate(myXpHistoryProvider);
          ref.invalidate(arenaLeaderboardProvider);
          await ref.read(homeControllerProvider.notifier).refresh();
        case Failure(:final message):
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) {
        setState(() => _isOpeningChest = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hudState = ref.watch(homeControllerProvider);
    final summary = hudState.summary;
    final queuedItems =
        ref.watch(uploadQueueProvider).asData?.value ??
        const <QueuedSubmission>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.studentHomeTitle),
        actions: [
          IconButton(
            tooltip: AppStrings.practiceTitle,
            onPressed: hudState.isOffline
                ? null
                : () => context.push(AppRoutes.studentPractice),
            icon: const Icon(Icons.quiz_rounded),
          ),
          IconButton(
            tooltip: AppStrings.signOut,
            onPressed: () =>
                ref.read(authControllerProvider.notifier).signOut(),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      floatingActionButton: summary == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () async {
                await context.push<void>(AppRoutes.studentUpload);
                if (context.mounted) {
                  await ref.read(homeControllerProvider.notifier).refresh();
                }
              },
              backgroundColor: context.palette.primary,
              foregroundColor: context.palette.onPrimary,
              icon: const Icon(Icons.camera_alt_rounded),
              label: const Text(AppStrings.uploadWorkFab),
            ),
      body: _buildBody(context, ref, hudState, queuedItems),
    );
  }

  Widget _buildBody(
    BuildContext context,
    WidgetRef ref,
    HomeHudState hudState,
    List<QueuedSubmission> queuedItems,
  ) {
    final summary = hudState.summary;

    if (summary == null && hudState.isLoading) {
      return const SkeletonList(itemCount: 4, linesPerCard: 3);
    }

    if (summary == null) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Center(
          child: ErrorState(
            message: hudState.errorMessage ?? AppStrings.loadHomeError,
            onRetry: () => ref.read(homeControllerProvider.notifier).refresh(),
          ),
        ),
      );
    }

    final syncNotice = summary.streakSync;

    final leftChildren = <Widget>[
      if (hudState.isOffline) ...[
        const OfflineBanner(),
        const SizedBox(height: AppSpacing.md),
      ],
      if (queuedItems.isNotEmpty) ...[
        GameCard(
          accentColor: context.palette.warning,
          child: Row(
            children: [
              Icon(Icons.cloud_upload_outlined, color: context.palette.warning),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  '${queuedItems.length} '
                  'photo${queuedItems.length == 1 ? '' : 's'} '
                  '${AppStrings.queuedWaitingLabel}',
                  style: AppTextStyles.caption,
                ),
              ),
              TextButton(
                onPressed: _isRetryingQueue
                    ? null
                    : hudState.isOffline
                    ? () => context.push(AppRoutes.studentUpload)
                    : _retryQueuedUploads,
                child: Text(
                  hudState.isOffline
                      ? AppStrings.openUploadsButton
                      : AppStrings.retryAllButton,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
      if (syncNotice != null &&
          syncNotice.streakLost &&
          syncNotice.conversionXp > 0) ...[
        GameCard(
          accentColor: context.palette.flame,
          child: Text(
            'Streak lost, but your ${syncNotice.oldStreak} days became '
            '+${syncNotice.conversionXp} XP!',
            style: AppTextStyles.body,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
      GameCard(
        accentColor: summary.sprintActive
            ? context.palette.flame
            : context.palette.xpGold,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: context.palette.primary.withValues(
                        alpha: 0.22,
                      ),
                      child: Text(
                        summary.nickname.isNotEmpty
                            ? summary.nickname[0].toUpperCase()
                            : '?',
                        style: AppTextStyles.title.copyWith(
                          color: context.palette.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Flexible(
                      child: Text(
                        summary.nickname,
                        style: AppTextStyles.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                if (summary.daysUntilExam != null)
                  CountdownPill(daysLeft: summary.daysUntilExam!),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            XpBar(
              level: summary.level,
              currentXp: summary.totalXp,
              levelStartXp: summary.levelStartXp,
              nextLevelXp: summary.nextLevelXp,
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                StreakFlame(
                  streakDays: summary.streak,
                  freezes: summary.freezes,
                ),
                if (summary.doubleXpActive)
                  Chip(
                    avatar: Icon(
                      Icons.flash_on_rounded,
                      size: 16,
                      color: context.palette.onXpGold,
                    ),
                    label: Text(
                      AppStrings.doubleXpActiveBadge,
                      style: AppTextStyles.caption.copyWith(
                        color: context.palette.onXpGold,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    backgroundColor: context.palette.xpGold,
                    side: BorderSide.none,
                  ),
              ],
            ),
          ],
        ),
      ),
      if (summary.sprintActive) ...[
        const SizedBox(height: AppSpacing.md),
        _FinalSprintBanner(
          doneBlocks: summary.todayDoneBlocks > 0
              ? summary.todayDoneBlocks
              : summary.todayBlocks.where((b) => b.isDone).length,
          targetBlocks: summary.dailyTargetBlocks,
        ),
      ],
      const SizedBox(height: AppSpacing.xl),
      const Text(AppStrings.homeTodayTitle, style: AppTextStyles.title),
      const SizedBox(height: AppSpacing.md),
      if (summary.todayBlocks.isEmpty) ...[
        const EmptyState(
          icon: Icons.bolt_rounded,
          title: AppStrings.homeNoBlocksTitle,
          subtitle: AppStrings.homeNoBlocksSubtitle,
        ),
        const SizedBox(height: AppSpacing.md),
        BigButton(
          label: AppStrings.goToPlanButton,
          icon: Icons.calendar_today_rounded,
          onPressed: () => context.go(AppRoutes.studentPlan),
        ),
      ] else ...[
        for (final block in summary.todayBlocks) ...[
          _TodayBlockCard(
            block: block,
            isOffline: hudState.isOffline,
            onStart: () => _startBlock(block),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    ];

    final rightChildren = <Widget>[
      if (summary.dailyQuests.isNotEmpty) ...[
        const Text(AppStrings.dailyQuestsTitle, style: AppTextStyles.title),
        const SizedBox(height: AppSpacing.md),
        for (final quest in summary.dailyQuests) ...[
          QuestTile(quest: quest),
          const SizedBox(height: AppSpacing.sm),
        ],
        const SizedBox(height: AppSpacing.xs),
        MysteryChestCard(
          ready: summary.chestReady,
          opened: summary.chestOpened,
          isOpening: _isOpeningChest,
          onOpen: hudState.isOffline || _isOpeningChest
              ? null
              : () => _openDailyChest(summary),
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
      WeeklyGoalCard(
        approved: summary.weeklyApprovedSubmissions,
        target: summary.weeklySubmissionTarget,
        onUploadTap: () async {
          await context.push<void>(AppRoutes.studentUpload);
          if (context.mounted) {
            await ref.read(homeControllerProvider.notifier).refresh();
          }
        },
      ),
    ];

    return RefreshIndicator(
      onRefresh: () => ref.read(homeControllerProvider.notifier).refresh(),
      child: ResponsiveTwoColumn(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          96,
        ),
        gap: AppSpacing.lg,
        leftFlex: 6,
        rightFlex: 5,
        leftChildren: leftChildren,
        rightChildren: rightChildren,
      ),
    );
  }
}

class _FinalSprintBanner extends StatelessWidget {
  const _FinalSprintBanner({
    required this.doneBlocks,
    required this.targetBlocks,
  });

  final int doneBlocks;
  final int targetBlocks;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final progress = targetBlocks > 0
        ? (doneBlocks / targetBlocks).clamp(0.0, 1.0)
        : 0.0;

    return GameCard(
      accentColor: p.flame,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.bolt_rounded,
                      size: 18,
                      color: p.flame,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        AppStrings.finalSprintTitle,
                        style: AppTextStyles.subtitle.copyWith(
                          color: p.flame,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  '${AppStrings.finalSprintTargetLabel}: '
                  '$doneBlocks / $targetBlocks',
                  style: AppTextStyles.caption.copyWith(
                    color: context.palette.textHigh,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.chip),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: context.palette.surfaceHigh,
              valueColor: AlwaysStoppedAnimation<Color>(context.palette.flame),
            ),
          ),
        ],
      ),
    );
  }
}

class _TodayBlockCard extends StatelessWidget {
  const _TodayBlockCard({
    required this.block,
    required this.isOffline,
    required this.onStart,
  });

  final TodayStudyBlock block;
  final bool isOffline;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final accent = block.subjectColorHex == null
        ? p.primary
        : AppColors.fromSubjectHex(block.subjectColorHex!);

    return GameCard(
      accentColor: accent,
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: accent.withValues(alpha: 0.2),
            child: Icon(block.iconData, color: accent),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${block.subjectName ?? AppStrings.selectSubjectLabel} · '
                  '${block.shortTime} · ${block.durationMin} min',
                  style: AppTextStyles.caption.copyWith(color: accent),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(block.title, style: AppTextStyles.subtitle),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          if (block.isDone)
            Chip(
              avatar: Icon(
                Icons.check_circle_rounded,
                size: 18,
                color: p.success,
              ),
              label: Text(
                '+${block.xpAwarded} XP',
                style: AppTextStyles.caption.copyWith(
                  color: p.success,
                  fontWeight: FontWeight.w700,
                ),
              ),
              backgroundColor: p.success.withValues(alpha: 0.14),
              side: BorderSide.none,
            )
          else
            FilledButton(
              onPressed: isOffline ? null : onStart,
              child: Text(
                block.isStarted
                    ? AppStrings.resumeBlockButton
                    : AppStrings.startBlockButton,
              ),
            ),
        ],
      ),
    );
  }
}
