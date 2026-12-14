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

/// Mentor Dashboard: one card per student with Quest Score, streak, weekly XP, and pending dot.
class MentorDashboardScreen extends ConsumerWidget {
  const MentorDashboardScreen({super.key});

  Widget _buildStudentTile(
    BuildContext context,
    MentorStudentOverview student,
  ) {
    return GestureDetector(
      onTap: () => context.push(
        '${AppRoutes.mentorStudentDetail}/${student.studentId}',
        extra: student.displayName,
      ),
      child: _OverviewStudentCard(
        student: student,
        onTapPending: () => context.go(AppRoutes.mentorReview),
      ),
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

          return RefreshIndicator(
            onRefresh: () =>
                ref.read(mentorDashboardProvider.notifier).refresh(),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= AppBreakpoints.twoColumn;
                if (!isWide) {
                  return ResponsiveCenter(
                    maxWidth: AppBreakpoints.contentMaxWidth,
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      itemCount: students.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, index) =>
                          _buildStudentTile(context, students[index]),
                    ),
                  );
                }

                final rowCount = (students.length / 2).ceil();
                return ResponsiveCenter(
                  maxWidth: AppBreakpoints.wideContentMaxWidth,
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: rowCount,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.md),
                    itemBuilder: (context, rowIndex) {
                      final left = students[rowIndex * 2];
                      final rightIndex = rowIndex * 2 + 1;
                      final right = rightIndex < students.length
                          ? students[rightIndex]
                          : null;
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _buildStudentTile(context, left)),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: right == null
                                ? const SizedBox.shrink()
                                : _buildStudentTile(context, right),
                          ),
                        ],
                      );
                    },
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

class _OverviewStudentCard extends StatelessWidget {
  const _OverviewStudentCard({
    required this.student,
    required this.onTapPending,
  });

  final MentorStudentOverview student;
  final VoidCallback onTapPending;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final hasPending = student.pendingReviews > 0;
    final accent = hasPending ? p.danger : p.primary;

    return GameCard(
      accentColor: accent,
      style: hasPending ? GameCardStyle.action : GameCardStyle.tonal,
      accentPlacement: hasPending
          ? GameCardAccent.leftBar
          : GameCardAccent.none,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(AppRadius.card),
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
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '@${student.nickname} · '
                      '${AppStrings.levelPrefix} ${student.level}',
                      style: AppTextStyles.caption,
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
                  style: AppTextStyles.caption,
                ),
                if (hasPending)
                  InkWell(
                    onTap: onTapPending,
                    borderRadius: BorderRadius.circular(AppRadius.chip),
                    child: StatusPill(
                      label: '${student.pendingReviews} pending',
                      icon: Icons.rate_review_rounded,
                      color: p.danger,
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
