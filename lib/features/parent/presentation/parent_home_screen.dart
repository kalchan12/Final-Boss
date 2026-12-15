import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/mentor/presentation/student_detail_charts.dart';
import 'package:final_boss/features/parent/domain/parent_overview.dart';
import 'package:final_boss/features/parent/presentation/parent_providers.dart';
import 'package:final_boss/shared/widgets/app_icon_badge.dart';
import 'package:final_boss/shared/widgets/countdown_pill.dart';
import 'package:final_boss/shared/widgets/error_state.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/quest_score_card.dart';
import 'package:final_boss/shared/widgets/responsive_layout.dart';
import 'package:final_boss/shared/widgets/skeleton_box.dart';
import 'package:final_boss/shared/widgets/streak_flame.dart';
import 'package:final_boss/shared/widgets/weekly_goal_card.dart';
import 'package:final_boss/shared/widgets/xp_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Read-only progress view for a parent linked to a student.
class ParentHomeScreen extends ConsumerWidget {
  const ParentHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final overviewAsync = ref.watch(parentOverviewProvider);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIconBadge(
              icon: Icons.family_restroom_rounded,
              color: p.primary,
              size: 32,
              iconSize: 18,
              filled: true,
            ),
            const SizedBox(width: AppSpacing.sm),
            const Text(AppStrings.parentOverviewTitle),
          ],
        ),
        actions: [
          IconButton(
            tooltip: AppStrings.refreshTooltip,
            onPressed: () => ref.invalidate(parentOverviewProvider),
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: AppStrings.signOut,
            onPressed: () =>
                ref.read(authControllerProvider.notifier).signOut(),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(parentOverviewProvider.future),
        child: overviewAsync.when(
          loading: () => ResponsiveCenter(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: const SkeletonList(itemCount: 4),
          ),
          error: (error, _) => ResponsiveCenter(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ErrorState(
              message: error.toString().replaceFirst('Bad state: ', ''),
              onRetry: () => ref.invalidate(parentOverviewProvider),
            ),
          ),
          data: (overview) => _ParentOverviewBody(overview: overview),
        ),
      ),
    );
  }
}

class _ParentOverviewBody extends StatelessWidget {
  const _ParentOverviewBody({required this.overview});

  final ParentOverview overview;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        ResponsiveCenter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GameCard(
                accentColor: p.primary,
                hero: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        AppIconBadge(
                          icon: Icons.school_rounded,
                          color: p.primary,
                          size: 44,
                          iconSize: 22,
                          filled: true,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                overview.studentDisplayName,
                                style: AppTextStyles.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                '@${overview.studentNickname}',
                                style: AppTextStyles.caption.copyWith(
                                  color: p.textMid,
                                ),
                              ),
                            ],
                          ),
                        ),
                        StatusPill(
                          label: AppStrings.parentReadOnlyBadge,
                          icon: Icons.visibility_outlined,
                          color: p.info,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    XpBar(
                      level: overview.level,
                      currentXp: overview.totalXp,
                      levelStartXp: overview.levelStartXp,
                      nextLevelXp: overview.nextLevelXp,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        StreakFlame(
                          streakDays: overview.streak,
                          freezes: overview.freezes,
                        ),
                        if (overview.daysUntilExam != null)
                          CountdownPill(
                            daysLeft: overview.daysUntilExam!,
                          ),
                        StatusPill(
                          label:
                              '${AppStrings.parentTodayBlocksLabel}: ${overview.todayDoneBlocks}/${overview.todayPlannedBlocks}',
                          icon: Icons.check_circle_outline_rounded,
                          color: p.success,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              QuestScoreCard(score: overview.questScore),
              const SizedBox(height: AppSpacing.md),
              WeeklyGoalCard(
                approved: overview.weeklyApprovedSubmissions,
                target: overview.weeklySubmissionTarget,
              ),
              const SizedBox(height: AppSpacing.md),
              AdherenceHeatmapCard(days: overview.adherenceLast14),
              const SizedBox(height: AppSpacing.md),
              if (overview.recentMockTests.isNotEmpty)
                MockScoreChartCard(mocks: overview.recentMockTests)
              else
                GameCard(
                  accentColor: p.info,
                  child: Text(
                    AppStrings.parentNoMocksYet,
                    style: AppTextStyles.caption.copyWith(color: p.textMid),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
