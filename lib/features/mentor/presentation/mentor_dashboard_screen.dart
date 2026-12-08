import 'package:final_boss/core/router/app_router.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/mentor/domain/mentor_overview_models.dart';
import 'package:final_boss/features/mentor/presentation/mentor_dashboard_providers.dart';
import 'package:final_boss/shared/widgets/big_button.dart';
import 'package:final_boss/shared/widgets/empty_state.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/streak_flame.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Mentor Dashboard: one card per student with Quest Score, streak, weekly XP, and pending dot.
class MentorDashboardScreen extends ConsumerWidget {
  const MentorDashboardScreen({super.key});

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
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (_, _) => Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Center(
            child: GameCard(
              accentColor: AppColors.danger,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    AppStrings.loadDashboardError,
                    style: AppTextStyles.body,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  BigButton(
                    label: AppStrings.retryButton,
                    onPressed: () =>
                        ref.read(mentorDashboardProvider.notifier).refresh(),
                  ),
                ],
              ),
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
            child: ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.lg),
              itemCount: students.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, index) => GestureDetector(
                onTap: () => context.push(
                  '${AppRoutes.mentorStudentDetail}/${students[index].studentId}',
                  extra: students[index].displayName,
                ),
                child: _OverviewStudentCard(
                  student: students[index],
                  onTapPending: () => context.go(AppRoutes.mentorReview),
                ),
              ),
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
    final hasPending = student.pendingReviews > 0;

    return GameCard(
      accentColor: hasPending ? AppColors.danger : AppColors.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(student.displayName, style: AppTextStyles.title),
                    Text(
                      '@${student.nickname} · '
                      '${AppStrings.levelPrefix} ${student.level}',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(AppRadius.chip),
                ),
                child: Text(
                  '${AppStrings.questScoreLabel}: ${student.questScore}',
                  style: AppTextStyles.statNumber.copyWith(
                    fontSize: 15,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StreakFlame(
                streakDays: student.streak,
                freezes: student.freezes,
              ),
              Text(
                '+${student.xpThisWeek} XP ${AppStrings.xpThisWeekLabel}',
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.xpGold,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                student.lastActiveDate != null
                    ? '${AppStrings.lastActiveLabel}: ${student.lastActiveDate}'
                    : AppStrings.neverActiveLabel,
                style: AppTextStyles.caption,
              ),
              if (hasPending)
                ActionChip(
                  onPressed: onTapPending,
                  avatar: const Icon(
                    Icons.circle,
                    size: 10,
                    color: AppColors.danger,
                  ),
                  label: Text('${student.pendingReviews} pending'),
                  backgroundColor: AppColors.danger.withValues(alpha: 0.16),
                  side: BorderSide.none,
                  labelStyle: AppTextStyles.caption.copyWith(
                    color: AppColors.danger,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
