import 'package:final_boss/core/router/app_router.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/mentor/domain/mentor_overview_models.dart';
import 'package:final_boss/features/mentor/presentation/mentor_dashboard_providers.dart';
import 'package:final_boss/shared/widgets/app_icon_badge.dart';
import 'package:final_boss/shared/widgets/big_button.dart';
import 'package:final_boss/shared/widgets/empty_state.dart';
import 'package:final_boss/shared/widgets/error_state.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/responsive_layout.dart';
import 'package:final_boss/shared/widgets/skeleton_box.dart';
import 'package:final_boss/shared/widgets/streak_flame.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Mentor Dashboard: top cohort KPI pulse strip + clean student overview cards.
class MentorDashboardScreen extends ConsumerWidget {
  const MentorDashboardScreen({super.key});

  Widget _buildStudentTile(
    BuildContext context,
    MentorStudentOverview student,
  ) {
    return _OverviewStudentCard(
      student: student,
      onTap: () => context.push(
        '${AppRoutes.mentorStudentDetail}/${student.studentId}',
        extra: student.displayName,
      ),
      onTapPending: () => context.go(AppRoutes.mentorReview),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overviewAsync = ref.watch(mentorDashboardProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.mentorDashboardTitle),
        actions: [
          IconButton(
            tooltip: AppStrings.refreshTooltip,
            onPressed: () =>
                ref.read(mentorDashboardProvider.notifier).refresh(),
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
      body: overviewAsync.when(
        loading: () => const SkeletonList(itemCount: 3, linesPerCard: 3),
        error: (_, _) => Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Center(
            child: ErrorState(
              message: AppStrings.loadDashboardError,
              onRetry: () =>
                  ref.read(mentorDashboardProvider.notifier).refresh(),
            ),
          ),
        ),
        data: (students) {
          if (students.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const EmptyState(
                      icon: Icons.dashboard_rounded,
                      title: AppStrings.mentorDashboardEmptyTitle,
                      subtitle: AppStrings.mentorDashboardEmptySubtitle,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    BigButton(
                      label: AppStrings.addStudentButton,
                      icon: Icons.person_add_rounded,
                      onPressed: () => context.go(AppRoutes.mentorStudents),
                    ),
                  ],
                ),
              ),
            );
          }

          final totalPending = students.fold<int>(
            0,
            (sum, s) => sum + s.pendingReviews,
          );
          final avgScore =
              (students.fold<int>(0, (sum, s) => sum + s.questScore) /
                      students.length)
                  .round();
          final activeStreaks = students.where((s) => s.streak > 0).length;

          return RefreshIndicator(
            onRefresh: () =>
                ref.read(mentorDashboardProvider.notifier).refresh(),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= AppBreakpoints.twoColumn;
                final pulseHeader = _CohortPulseCard(
                  totalPending: totalPending,
                  avgQuestScore: avgScore,
                  activeStreaks: activeStreaks,
                  totalStudents: students.length,
                  onTapPending: totalPending > 0
                      ? () => context.go(AppRoutes.mentorReview)
                      : null,
                );

                if (!isWide) {
                  return ResponsiveCenter(
                    maxWidth: AppBreakpoints.contentMaxWidth,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      children: [
                        pulseHeader,
                        const SizedBox(height: AppSpacing.md),
                        for (var i = 0; i < students.length; i++) ...[
                          if (i > 0) const SizedBox(height: AppSpacing.md),
                          _buildStudentTile(context, students[i]),
                        ],
                      ],
                    ),
                  );
                }

                final rowCount = (students.length / 2).ceil();
                return ResponsiveCenter(
                  maxWidth: AppBreakpoints.wideContentMaxWidth,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    children: [
                      pulseHeader,
                      const SizedBox(height: AppSpacing.md),
                      for (var rowIndex = 0; rowIndex < rowCount; rowIndex++) ...[
                        if (rowIndex > 0) const SizedBox(height: AppSpacing.md),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _buildStudentTile(
                                context,
                                students[rowIndex * 2],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: rowIndex * 2 + 1 < students.length
                                  ? _buildStudentTile(
                                      context,
                                      students[rowIndex * 2 + 1],
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _CohortPulseCard extends StatelessWidget {
  const _CohortPulseCard({
    required this.totalPending,
    required this.avgQuestScore,
    required this.activeStreaks,
    required this.totalStudents,
    this.onTapPending,
  });

  final int totalPending;
  final int avgQuestScore;
  final int activeStreaks;
  final int totalStudents;
  final VoidCallback? onTapPending;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GameCard(
      accentPlacement: GameCardAccent.none,
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.md,
        horizontal: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onTapPending,
              borderRadius: BorderRadius.circular(AppRadius.card),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: _PulseMetric(
                  value: '$totalPending',
                  label: 'Reviews',
                  color: totalPending > 0 ? p.flame : p.textMid,
                ),
              ),
            ),
          ),
          Container(width: 1, height: 28, color: p.border),
          Expanded(
            child: _PulseMetric(
              value: '$avgQuestScore',
              label: 'Avg Score',
              color: p.primary,
            ),
          ),
          Container(width: 1, height: 28, color: p.border),
          Expanded(
            child: _PulseMetric(
              value: '$activeStreaks/$totalStudents',
              label: 'On Streak',
              color: p.success,
            ),
          ),
        ],
      ),
    );
  }
}

class _PulseMetric extends StatelessWidget {
  const _PulseMetric({
    required this.value,
    required this.label,
    required this.color,
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: AppTextStyles.statNumber.copyWith(color: color),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(color: p.textMid),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _OverviewStudentCard extends StatelessWidget {
  const _OverviewStudentCard({
    required this.student,
    required this.onTap,
    required this.onTapPending,
  });

  final MentorStudentOverview student;
  final VoidCallback onTap;
  final VoidCallback onTapPending;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final hasPending = student.pendingReviews > 0;
    final accent = hasPending ? p.flame : p.primary;

    return GameCard(
      accentColor: accent,
      accentPlacement:
          hasPending ? GameCardAccent.leftBar : GameCardAccent.none,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                  border: Border.all(color: accent.withValues(alpha: 0.35)),
                ),
                child: Center(
                  child: Text(
                    student.displayName.isNotEmpty
                        ? student.displayName[0].toUpperCase()
                        : '?',
                    style: AppTextStyles.subtitle.copyWith(color: accent),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student.displayName,
                      style: AppTextStyles.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '@${student.nickname} · '
                      '${AppStrings.levelPrefix} ${student.level}',
                      style: AppTextStyles.caption.copyWith(color: p.textMid),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              StatusPill(
                label: '${AppStrings.questScoreLabel}: ${student.questScore}',
                color: p.primary,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Divider(height: 1, color: p.border),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StreakFlame(streakDays: student.streak, freezes: student.freezes),
              Text(
                '+${student.xpThisWeek} XP ${AppStrings.xpThisWeekLabel}',
                style: AppTextStyles.caption.copyWith(
                  color: p.xpGold,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  student.lastActiveDate != null
                      ? '${AppStrings.lastActiveLabel}: ${student.lastActiveDate}'
                      : AppStrings.neverActiveLabel,
                  style: AppTextStyles.caption.copyWith(color: p.textMid),
                ),
                if (hasPending)
                  InkWell(
                    onTap: onTapPending,
                    borderRadius: BorderRadius.circular(AppRadius.chip),
                    child: StatusPill(
                      label: '${student.pendingReviews} pending',
                      icon: Icons.rate_review_rounded,
                      color: p.flame,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
