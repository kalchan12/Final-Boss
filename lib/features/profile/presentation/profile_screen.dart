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
import 'package:final_boss/shared/widgets/app_icon_badge.dart';
import 'package:final_boss/shared/widgets/big_button.dart';
import 'package:final_boss/shared/widgets/error_state.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/quest_score_card.dart';
import 'package:final_boss/shared/widgets/responsive_layout.dart';
import 'package:final_boss/shared/widgets/skeleton_box.dart';
import 'package:final_boss/shared/widgets/streak_flame.dart';
import 'package:final_boss/shared/widgets/theme_selector_card.dart';
import 'package:final_boss/shared/widgets/weekly_goal_card.dart';
import 'package:final_boss/shared/widgets/xp_bar.dart';
import 'package:final_boss/shared/widgets/xp_history_card.dart';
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
    final xpHistoryAsync = ref.watch(myXpHistoryProvider);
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
        onRefresh: () async {
          ref.invalidate(myXpHistoryProvider);
          await ref.read(questScoreProvider.notifier).refresh();
        },
        child: Builder(
          builder: (context) {
            final p = context.palette;
            final headerCard = summary == null
                ? null
                : GameCard(
                    accentColor: p.xpGold,
                    hero: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    p.xpGold,
                                    Color.lerp(p.xpGold, p.flame, 0.25)!,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.card,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  summary.nickname.isNotEmpty
                                      ? summary.nickname[0].toUpperCase()
                                      : '?',
                                  style: AppTextStyles.title.copyWith(
                                    color: p.onXpGold,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    summary.nickname,
                                    style: AppTextStyles.title,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (profile != null)
                                    Text(
                                      profile.displayName,
                                      style: AppTextStyles.caption,
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            StatusPill(
                              label: LevelTitles.titleForLevel(summary.level),
                              icon: Icons.auto_awesome_rounded,
                              color: p.xpGold,
                            ),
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
                  );

            final questScoreCard = questScoreAsync.when(
              loading: () => const SkeletonCard(lines: 4),
              error: (_, _) => ErrorState(
                message: AppStrings.loadQuestScoreError,
                onRetry: () => ref.invalidate(questScoreProvider),
              ),
              data: (score) => QuestScoreCard(score: score),
            );

            final badgesCard = badgesAsync.when(
              loading: () => const SkeletonCard(lines: 2),
              error: (_, _) => const SizedBox.shrink(),
              data: (badges) => BadgesGrid(badges: badges),
            );

            final weeklyGoalCard = summary == null
                ? null
                : WeeklyGoalCard(
                    approved: summary.weeklyApprovedSubmissions,
                    target: summary.weeklySubmissionTarget,
                    onUploadTap: () => context.push(AppRoutes.studentUpload),
                  );

            final xpHistoryCard = xpHistoryAsync.when(
              loading: () => const SkeletonCard(lines: 3),
              error: (_, _) => ErrorState(
                message: AppStrings.loadXpHistoryError,
                onRetry: () => ref.invalidate(myXpHistoryProvider),
              ),
              data: (entries) => XpHistoryCard(entries: entries),
            );

            final practiceCard = GameCard(
              accentColor: p.primary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      AppIconBadge(
                        icon: Icons.quiz_rounded,
                        color: p.primary,
                        size: 40,
                        iconSize: 20,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      const Expanded(
                        child: Text(
                          AppStrings.practiceCardTitle,
                          style: AppTextStyles.subtitle,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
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
            );

            final gameLockCard = GameCard(
              accentColor: p.info,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      AppIconBadge(
                        icon: Icons.shield_rounded,
                        color: p.info,
                        size: 40,
                        iconSize: 20,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      const Expanded(
                        child: Text(
                          AppStrings.gameLockSetupTitle,
                          style: AppTextStyles.subtitle,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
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
            );

            final soundCard = GameCard(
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
                activeTrackColor: p.primary,
              ),
            );

            return ResponsiveTwoColumn(
              padding: const EdgeInsets.all(AppSpacing.lg),
              gap: AppSpacing.lg,
              leftChildren: [
                if (headerCard != null) ...[
                  headerCard,
                  const SizedBox(height: AppSpacing.lg),
                ],
                practiceCard,
                const SizedBox(height: AppSpacing.lg),
                gameLockCard,
                const SizedBox(height: AppSpacing.lg),
                const ThemeSelectorCard(),
                const SizedBox(height: AppSpacing.lg),
                soundCard,
              ],
              rightChildren: [
                questScoreCard,
                if (weeklyGoalCard != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  weeklyGoalCard,
                ],
                const SizedBox(height: AppSpacing.lg),
                badgesCard,
                const SizedBox(height: AppSpacing.lg),
                xpHistoryCard,
              ],
              mobileChildren: [
                if (headerCard != null) ...[
                  headerCard,
                  const SizedBox(height: AppSpacing.lg),
                ],
                questScoreCard,
                if (weeklyGoalCard != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  weeklyGoalCard,
                ],
                const SizedBox(height: AppSpacing.lg),
                badgesCard,
                const SizedBox(height: AppSpacing.lg),
                xpHistoryCard,
                const SizedBox(height: AppSpacing.lg),
                practiceCard,
                const SizedBox(height: AppSpacing.lg),
                gameLockCard,
                const SizedBox(height: AppSpacing.lg),
                const ThemeSelectorCard(),
                const SizedBox(height: AppSpacing.lg),
                soundCard,
              ],
            );
          },
        ),
      ),
    );
  }
}
