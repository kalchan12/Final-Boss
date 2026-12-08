import 'package:final_boss/core/router/app_router.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/core/utils/app_feedback.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/home/presentation/home_providers.dart';
import 'package:final_boss/features/profile/domain/level_titles.dart';
import 'package:final_boss/features/profile/presentation/badges_grid.dart';
import 'package:final_boss/features/profile/presentation/profile_providers.dart';
import 'package:final_boss/shared/widgets/big_button.dart';
import 'package:final_boss/shared/widgets/error_state.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/quest_score_card.dart';
import 'package:final_boss/shared/widgets/skeleton_box.dart';
import 'package:final_boss/shared/widgets/streak_flame.dart';
import 'package:final_boss/shared/widgets/theme_selector_card.dart';
import 'package:final_boss/shared/widgets/xp_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Student Profile screen with Quest Score ring, stats, and upcoming badges.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(homeControllerProvider).summary;
    final profile = ref.watch(authControllerProvider).profile;
    final questScoreAsync = ref.watch(questScoreProvider);
    final badgesAsync = ref.watch(studentBadgesProvider);
    final soundEnabled = ref.watch(soundEnabledProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.profileTitle),
        actions: [
          IconButton(
            tooltip: AppStrings.signOut,
            onPressed: () =>
                ref.read(authControllerProvider.notifier).signOut(),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(questScoreProvider.notifier).refresh(),
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            if (summary != null) ...[
              GameCard(
                accentColor: AppColors.xpGold,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                    children: [
                      Expanded(
                        child: Text(
                          summary.nickname,
                          style: AppTextStyles.display,
                        ),
                      ),
                      Chip(
                        label: Text(
                          LevelTitles.titleForLevel(summary.level),
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.xpGold,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        backgroundColor: AppColors.xpGold.withValues(alpha: 0.16),
                        side: BorderSide.none,
                      ),
                    ],
                  ),
                    if (profile != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(profile.displayName, style: AppTextStyles.caption),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    XpBar(
                      level: summary.level,
                      currentXp: summary.totalXp,
                      nextLevelXp: summary.nextLevelXp,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    StreakFlame(
                      streakDays: summary.streak,
                      freezes: summary.freezes,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Longest streak: ${summary.longestStreak} '
                      '${AppStrings.streakDaysLabel}',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            questScoreAsync.when(
              loading: () => const SkeletonCard(lines: 4),
              error: (_, _) => ErrorState(
                message: AppStrings.loadQuestScoreError,
                onRetry: () => ref.invalidate(questScoreProvider),
              ),
              data: (score) => QuestScoreCard(score: score),
            ),
            const SizedBox(height: AppSpacing.lg),
            badgesAsync.when(
              loading: () => const SkeletonCard(lines: 2),
              error: (_, _) => const SizedBox.shrink(),
              data: (badges) => BadgesGrid(badges: badges),
            ),
            const SizedBox(height: AppSpacing.lg),
            GameCard(
              accentColor: AppColors.primary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    AppStrings.practiceCardTitle,
                    style: AppTextStyles.subtitle,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  const Text(
                    AppStrings.practiceCardSubtitle,
                    style: AppTextStyles.caption,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  BigButton(
                    label: AppStrings.startPracticeButton,
                    icon: Icons.quiz_rounded,
                    onPressed: () => context.push(AppRoutes.studentPractice),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            GameCard(
              accentColor: AppColors.info,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    AppStrings.gameLockSetupTitle,
                    style: AppTextStyles.subtitle,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  const Text(
                    AppStrings.gameLockSetupProfileSubtitle,
                    style: AppTextStyles.caption,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  OutlinedButton.icon(
                    onPressed: () =>
                        context.push(AppRoutes.studentGameLockSetup),
                    icon: const Icon(Icons.shield_rounded),
                    label: const Text(AppStrings.gameLockOpenSetupButton),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const ThemeSelectorCard(),
            const SizedBox(height: AppSpacing.lg),
            GameCard(
              child: SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: soundEnabled,
                onChanged: (value) {
                  ref.read(soundEnabledProvider.notifier).setEnabled(value);
                },
                title: const Text(
                  AppStrings.soundEffectsTitle,
                  style: AppTextStyles.subtitle,
                ),
                subtitle: const Text(
                  AppStrings.soundEffectsSubtitle,
                  style: AppTextStyles.caption,
                ),
                activeTrackColor: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
