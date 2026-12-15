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
import 'package:final_boss/features/home/presentation/featured_home_carousel.dart';
import 'package:final_boss/features/home/presentation/home_providers.dart';
import 'package:final_boss/features/profile/domain/level_titles.dart';
import 'package:final_boss/features/profile/presentation/profile_providers.dart';
import 'package:final_boss/features/quests/data/quests_repository.dart';
import 'package:final_boss/features/quests/presentation/mystery_chest_card.dart';
import 'package:final_boss/features/submissions/data/upload_queue.dart';
import 'package:final_boss/features/submissions/presentation/submissions_providers.dart';
import 'package:final_boss/shared/widgets/app_icon_badge.dart';
import 'package:final_boss/shared/widgets/countdown_pill.dart';
import 'package:final_boss/shared/widgets/error_state.dart';
import 'package:final_boss/shared/widgets/featured_spotlight_card.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/offline_banner.dart';
import 'package:final_boss/shared/widgets/quest_tile.dart';
import 'package:final_boss/shared/widgets/responsive_layout.dart';
import 'package:final_boss/shared/widgets/reward_popup.dart';
import 'package:final_boss/shared/widgets/skeleton_box.dart';
import 'package:final_boss/shared/widgets/streak_flame.dart';
import 'package:final_boss/shared/widgets/user_avatar.dart';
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
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIconBadge(
              icon: Icons.shield_rounded,
              color: context.palette.primary,
              size: 30,
              iconSize: 16,
              filled: true,
            ),
            const SizedBox(width: AppSpacing.sm),
            const Flexible(
              child: Text(
                AppStrings.studentHomeTitle,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: AppStrings.practiceTitle,
            onPressed: hudState.isOffline
                ? null
                : () => context.push(AppRoutes.studentPractice),
            icon: Icon(
              Icons.quiz_rounded,
              color: context.palette.textMid,
            ),
          ),
          IconButton(
            tooltip: AppStrings.signOut,
            onPressed: () =>
                ref.read(authControllerProvider.notifier).signOut(),
            icon: Icon(
              Icons.logout_rounded,
              color: context.palette.textMid,
            ),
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

    final p = context.palette;
    final syncNotice = summary.streakSync;
    final doneBlocks = summary.todayBlocks.where((b) => b.isDone).length;
    final nextBlock = summary.todayBlocks.where((b) => !b.isDone).firstOrNull;
    final sprintDone = summary.todayDoneBlocks > 0
        ? summary.todayDoneBlocks
        : doneBlocks;

    final leftChildren = <Widget>[
      if (hudState.isOffline) ...[
        const OfflineBanner(),
        const SizedBox(height: AppSpacing.sm),
      ],
      if (queuedItems.isNotEmpty) ...[
        GameCard(
          accentColor: p.warning,
          style: GameCardStyle.standard,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              AppIconBadge(
                icon: Icons.cloud_upload_outlined,
                color: p.warning,
                size: 32,
                iconSize: 16,
              ),
              const SizedBox(width: AppSpacing.sm),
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
        const SizedBox(height: AppSpacing.sm),
      ],
      if (syncNotice != null &&
          syncNotice.streakLost &&
          syncNotice.conversionXp > 0) ...[
        GameCard(
          accentColor: p.flame,
          style: GameCardStyle.tonal,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              AppIconBadge(
                icon: Icons.local_fire_department_rounded,
                color: p.flame,
                size: 32,
                iconSize: 16,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Streak lost, but your ${syncNotice.oldStreak} days became '
                  '+${syncNotice.conversionXp} XP!',
                  style: AppTextStyles.caption.copyWith(color: p.textHigh),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
      FeaturedHomeCarousel(
        summary: summary,
        onArenaTap: () => context.go(AppRoutes.studentArena),
        onPlanTap: () => context.go(AppRoutes.studentPlan),
        onPracticeTap: () => context.push(AppRoutes.studentPractice),
        onNextBlockTap: nextBlock == null || hudState.isOffline
            ? null
            : () => _startBlock(nextBlock),
      ),
      const SizedBox(height: AppSpacing.md),
      _HeroPlayerCard(
        summary: summary,
        sprintDoneBlocks: sprintDone,
        onTapProfile: () => context.go(AppRoutes.studentProfile),
      ),
      const SizedBox(height: AppSpacing.lg),
      SectionHeader(
        title: AppStrings.homeTodayTitle,
        icon: Icons.bolt_rounded,
        accent: p.primary,
        trailing: summary.todayBlocks.isEmpty
            ? null
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  StatusPill(
                    label: '$doneBlocks / ${summary.todayBlocks.length}',
                    color: doneBlocks == summary.todayBlocks.length
                        ? p.success
                        : p.primary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  TextButton(
                    onPressed: () => context.go(AppRoutes.studentPlan),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                      ),
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text('Full Week'),
                  ),
                ],
              ),
      ),
      const SizedBox(height: AppSpacing.sm),
      if (summary.todayBlocks.isEmpty) ...[
        GameCard(
          style: GameCardStyle.tonal,
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              AppIconBadge(
                icon: Icons.calendar_today_rounded,
                color: p.primary,
                size: 36,
                iconSize: 18,
              ),
              const SizedBox(width: AppSpacing.md),
              const Expanded(
                child: Text(
                  AppStrings.homeNoBlocksTitle,
                  style: AppTextStyles.subtitle,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              FilledButton(
                onPressed: () => context.go(AppRoutes.studentPlan),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                ),
                child: const Text(AppStrings.goToPlanButton),
              ),
            ],
          ),
        ),
      ] else ...[
        GameCard(
          accentColor: p.primary,
          style: GameCardStyle.standard,
          accentPlacement: GameCardAccent.topGlow,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          child: Column(
            children: [
              for (var i = 0; i < summary.todayBlocks.length; i++) ...[
                _TodayBlockRow(
                  block: summary.todayBlocks[i],
                  isOffline: hudState.isOffline,
                  onStart: () => _startBlock(summary.todayBlocks[i]),
                ),
                if (i < summary.todayBlocks.length - 1)
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: p.border.withValues(alpha: 0.45),
                  ),
              ],
            ],
          ),
        ),
      ],
      const SizedBox(height: AppSpacing.md),
      _QuickLaunchRow(
        isOffline: hudState.isOffline,
        prizeSubtitle: summary.weeklyPrize?.hasMoney == true
            ? summary.weeklyPrize!.formattedMoney
            : AppStrings.rivalryTitle,
        onPracticeTap: () => context.push(AppRoutes.studentPractice),
        onArenaTap: () => context.go(AppRoutes.studentArena),
      ),
    ];

    final hasQuests = summary.dailyQuests.isNotEmpty;
    final questsDoneCount = summary.dailyQuests
        .where((q) => q.completed)
        .length;

    final rightChildren = <Widget>[
      SectionHeader(
        title: hasQuests ? AppStrings.dailyQuestsTitle : AppStrings.weeklyGoalTitle,
        icon: hasQuests ? Icons.auto_awesome_rounded : Icons.flag_rounded,
        accent: hasQuests ? p.xpGold : p.primary,
        trailing: hasQuests
            ? StatusPill(
                label: '$questsDoneCount / ${summary.dailyQuests.length}',
                color: p.xpGold,
              )
            : null,
      ),
      const SizedBox(height: AppSpacing.sm),
      GameCard(
        accentColor: hasQuests ? p.xpGold : p.primary,
        accentPlacement: GameCardAccent.topGlow,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Column(
          children: [
            if (hasQuests) ...[
              for (var i = 0; i < summary.dailyQuests.length; i++) ...[
                QuestTile(quest: summary.dailyQuests[i], grouped: true),
                if (i < summary.dailyQuests.length - 1)
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: p.border.withValues(alpha: 0.45),
                  ),
              ],
              Divider(
                height: 1,
                thickness: 1,
                color: p.border.withValues(alpha: 0.45),
              ),
              MysteryChestCard(
                ready: summary.chestReady,
                opened: summary.chestOpened,
                isOpening: _isOpeningChest,
                grouped: true,
                onOpen: hudState.isOffline || _isOpeningChest
                    ? null
                    : () => _openDailyChest(summary),
              ),
              Divider(
                height: 1,
                thickness: 1,
                color: p.border.withValues(alpha: 0.45),
              ),
            ],
            WeeklyGoalCard(
              approved: summary.weeklyApprovedSubmissions,
              target: summary.weeklySubmissionTarget,
              grouped: true,
              onUploadTap: () async {
                await context.push<void>(AppRoutes.studentUpload);
                if (context.mounted) {
                  await ref.read(homeControllerProvider.notifier).refresh();
                }
              },
            ),
          ],
        ),
      ),
    ];

    return RefreshIndicator(
      onRefresh: () => ref.read(homeControllerProvider.notifier).refresh(),
      child: ResponsiveTwoColumn(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          96,
        ),
        gap: AppSpacing.md,
        leftFlex: 6,
        rightFlex: 5,
        leftChildren: leftChildren,
        rightChildren: rightChildren,
      ),
    );
  }
}

/// Social player identity hero card with UserAvatar, rank crest, XP progress,
/// active streak/freeze chips, countdown pill, and sprint bar.
class _HeroPlayerCard extends StatelessWidget {
  const _HeroPlayerCard({
    required this.summary,
    required this.sprintDoneBlocks,
    required this.onTapProfile,
  });

  final HomeSummary summary;
  final int sprintDoneBlocks;
  final VoidCallback onTapProfile;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final rankTitle = LevelTitles.titleForLevel(summary.level);

    return GameCard(
      hero: true,
      accentColor: p.primary,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              UserAvatar(
                displayName: summary.nickname,
                avatarPath: summary.avatarPath,
                accentColor: p.primary,
                size: 44,
                borderWidth: 1.5,
                onTap: onTapProfile,
                tooltip: AppStrings.profileTitle,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      summary.nickname,
                      style: AppTextStyles.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      rankTitle,
                      style: AppTextStyles.caption.copyWith(
                        color: p.brightness == Brightness.dark
                            ? FeaturedSpotlightCard.brighten(p.primary)
                            : p.primary,
                        fontWeight: FontWeight.w800,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          XpBar(
            level: summary.level,
            currentXp: summary.totalXp,
            levelStartXp: summary.levelStartXp,
            nextLevelXp: summary.nextLevelXp,
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StreakFlame(
                streakDays: summary.streak,
                freezes: summary.freezes,
              ),
              if (summary.daysUntilExam != null)
                CountdownPill(daysLeft: summary.daysUntilExam!),
              if (summary.doubleXpActive)
                StatusPill(
                  label: AppStrings.doubleXpActiveBadge,
                  icon: Icons.flash_on_rounded,
                  color: p.xpGold,
                  solid: true,
                ),
            ],
          ),
          if (summary.sprintActive) ...[
            const SizedBox(height: AppSpacing.sm),
            _FinalSprintStrip(
              doneBlocks: sprintDoneBlocks,
              targetBlocks: summary.dailyTargetBlocks,
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickLaunchRow extends StatelessWidget {
  const _QuickLaunchRow({
    required this.isOffline,
    required this.prizeSubtitle,
    required this.onPracticeTap,
    required this.onArenaTap,
  });

  final bool isOffline;
  final String prizeSubtitle;
  final VoidCallback onPracticeTap;
  final VoidCallback onArenaTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: GameCard(
              accentColor: p.info,
              style: GameCardStyle.action,
              padding: const EdgeInsets.all(AppSpacing.md),
              onTap: isOffline ? null : onPracticeTap,
              child: Row(
                children: [
                  AppIconBadge(
                    icon: Icons.quiz_rounded,
                    color: p.info,
                    size: 38,
                    iconSize: 19,
                    filled: true,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Quick Quiz',
                          style: AppTextStyles.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          '+5 XP quiz',
                          style: AppTextStyles.caption.copyWith(
                            color: p.info,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: GameCard(
              accentColor: p.xpGold,
              style: GameCardStyle.action,
              padding: const EdgeInsets.all(AppSpacing.md),
              onTap: onArenaTap,
              child: Row(
                children: [
                  AppIconBadge(
                    icon: Icons.emoji_events_rounded,
                    color: p.xpGold,
                    size: 38,
                    iconSize: 19,
                    filled: true,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Leaderboard',
                          style: AppTextStyles.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          prizeSubtitle,
                          style: AppTextStyles.caption.copyWith(
                            color: p.xpGold,
                            fontWeight: FontWeight.w800,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FinalSprintStrip extends StatelessWidget {
  const _FinalSprintStrip({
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

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: p.flame.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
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
                    Icon(Icons.bolt_rounded, size: 15, color: p.flame),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        AppStrings.finalSprintTitle,
                        style: AppTextStyles.caption.copyWith(
                          color: p.flame,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  '${AppStrings.finalSprintTargetLabel}: '
                  '$doneBlocks / $targetBlocks',
                  style: AppTextStyles.caption.copyWith(
                    color: p.flame,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.chip),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: p.surface,
              valueColor: AlwaysStoppedAnimation<Color>(p.flame),
            ),
          ),
        ],
      ),
    );
  }
}

class _TodayBlockRow extends StatelessWidget {
  const _TodayBlockRow({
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

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          AppIconBadge(
            icon: block.iconData,
            color: accent,
            size: 36,
            iconSize: 18,
            filled: block.isDone,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  block.title,
                  style: AppTextStyles.body.copyWith(
                    fontWeight: FontWeight.w700,
                    color: block.isDone ? p.textMid : p.textHigh,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  block.isDone && block.actualMinutes > 0
                      ? '${block.subjectName ?? AppStrings.selectSubjectLabel} · '
                            '${block.actualMinutes}/${block.durationMin} min studied'
                      : '${block.subjectName ?? AppStrings.selectSubjectLabel} · '
                            '${block.shortTime} · ${block.durationMin} min',
                  style: AppTextStyles.caption.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          if (block.isDone)
            StatusPill(
              label: '+${block.xpAwarded} XP',
              icon: Icons.check_circle_rounded,
              color: p.success,
            )
          else
            FilledButton(
              onPressed: isOffline ? null : onStart,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 38),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              ),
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
