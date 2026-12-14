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
import 'package:final_boss/shared/widgets/error_state.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/quest_score_card.dart';
import 'package:final_boss/shared/widgets/responsive_layout.dart';
import 'package:final_boss/shared/widgets/skeleton_box.dart';
import 'package:final_boss/shared/widgets/theme_selector_card.dart';
import 'package:final_boss/shared/widgets/xp_bar.dart';
import 'package:final_boss/shared/widgets/xp_history_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Clean, uncluttered Student Profile with hero stats, Quest Score, badges, and preferences.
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

            final heroCard = summary == null
                ? null
                : GameCard(
                    accentColor: p.xpGold,
                    hero: true,
                    child: Column(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                p.xpGold,
                                Color.lerp(p.xpGold, p.flame, 0.25)!,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(AppRadius.card),
                          ),
                          child: Center(
                            child: Text(
                              summary.nickname.isNotEmpty
                                  ? summary.nickname[0].toUpperCase()
                                  : '?',
                              style: AppTextStyles.display.copyWith(
                                color: p.onXpGold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          summary.nickname,
                          style: AppTextStyles.display,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.xs,
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (profile != null)
                              Text(
                                profile.displayName,
                                style: AppTextStyles.caption,
                              ),
                            StatusPill(
                              label: LevelTitles.titleForLevel(summary.level),
                              icon: Icons.auto_awesome_rounded,
                              color: p.xpGold,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.md,
                            horizontal: AppSpacing.sm,
                          ),
                          decoration: BoxDecoration(
                            color: p.surfaceHigh.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(AppRadius.card),
                            border: Border.all(color: p.border),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _StatColumn(
                                  value: '${summary.totalXp}',
                                  label: 'Total XP',
                                  color: p.xpGold,
                                ),
                              ),
                              _VerticalHairline(color: p.border),
                              Expanded(
                                child: _StatColumn(
                                  value: '${summary.streak}d',
                                  label: 'Streak',
                                  color: p.flame,
                                ),
                              ),
                              _VerticalHairline(color: p.border),
                              Expanded(
                                child: _StatColumn(
                                  value: '${summary.longestStreak}d',
                                  label: 'Best',
                                  color: p.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        XpBar(
                          level: summary.level,
                          currentXp: summary.totalXp,
                          levelStartXp: summary.levelStartXp,
                          nextLevelXp: summary.nextLevelXp,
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

            final xpHistoryCard = xpHistoryAsync.when(
              loading: () => const SkeletonCard(lines: 3),
              error: (_, _) => ErrorState(
                message: AppStrings.loadXpHistoryError,
                onRetry: () => ref.invalidate(myXpHistoryProvider),
              ),
              data: (entries) => XpHistoryCard(entries: entries),
            );

            final toolsAndPrefsCard = GameCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _ProfileActionTile(
                    icon: Icons.quiz_rounded,
                    color: p.primary,
                    title: AppStrings.practiceCardTitle,
                    subtitle: AppStrings.practiceCardSubtitle,
                    onTap: () => context.push(AppRoutes.studentPractice),
                  ),
                  Divider(height: 1, color: p.border),
                  _ProfileActionTile(
                    icon: Icons.shield_rounded,
                    color: p.info,
                    title: AppStrings.gameLockSetupTitle,
                    subtitle: AppStrings.gameLockSetupProfileSubtitle,
                    onTap: () => context.push(AppRoutes.studentGameLockSetup),
                  ),
                  Divider(height: 1, color: p.border),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.xs,
                    ),
                    child: SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      value: soundEnabled,
                      onChanged: (value) {
                        ref
                            .read(soundEnabledProvider.notifier)
                            .setEnabled(value);
                      },
                      secondary: AppIconBadge(
                        icon: Icons.volume_up_rounded,
                        color: p.xpGold,
                        size: 36,
                        iconSize: 18,
                      ),
                      title: const Text(
                        AppStrings.soundEffectsTitle,
                        style: AppTextStyles.body,
                      ),
                      subtitle: const Text(
                        AppStrings.soundEffectsSubtitle,
                        style: AppTextStyles.caption,
                      ),
                      activeTrackColor: p.primary,
                    ),
                  ),
                ],
              ),
            );

            return ResponsiveTwoColumn(
              padding: const EdgeInsets.all(AppSpacing.lg),
              gap: AppSpacing.lg,
              leftChildren: [
                if (heroCard != null) ...[
                  heroCard,
                  const SizedBox(height: AppSpacing.lg),
                ],
                toolsAndPrefsCard,
                const SizedBox(height: AppSpacing.lg),
                const ThemeSelectorCard(),
              ],
              rightChildren: [
                questScoreCard,
                const SizedBox(height: AppSpacing.lg),
                badgesCard,
                const SizedBox(height: AppSpacing.lg),
                xpHistoryCard,
              ],
              mobileChildren: [
                if (heroCard != null) ...[
                  heroCard,
                  const SizedBox(height: AppSpacing.lg),
                ],
                questScoreCard,
                const SizedBox(height: AppSpacing.lg),
                badgesCard,
                const SizedBox(height: AppSpacing.lg),
                xpHistoryCard,
                const SizedBox(height: AppSpacing.lg),
                const ThemeSelectorCard(),
                const SizedBox(height: AppSpacing.lg),
                toolsAndPrefsCard,
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({
    required this.value,
    required this.label,
    required this.color,
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: AppTextStyles.statNumber.copyWith(color: color),
        ),
        const SizedBox(height: 2),
        Text(label, style: AppTextStyles.caption),
      ],
    );
  }
}

class _VerticalHairline extends StatelessWidget {
  const _VerticalHairline({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 28, color: color);
  }
}

class _ProfileActionTile extends StatelessWidget {
  const _ProfileActionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xs,
      ),
      leading: AppIconBadge(
        icon: icon,
        color: color,
        size: 36,
        iconSize: 18,
      ),
      title: Text(
        title,
        style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        subtitle,
        style: AppTextStyles.caption,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Icon(Icons.chevron_right_rounded, color: p.textMid),
    );
  }
}
