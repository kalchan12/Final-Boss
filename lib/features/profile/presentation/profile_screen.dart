import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/home/presentation/home_providers.dart';
import 'package:final_boss/shared/widgets/empty_state.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/streak_flame.dart';
import 'package:final_boss/shared/widgets/xp_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Student Profile screen showing current stats (badges & Quest Score ring come in Phase 2).
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(homeControllerProvider).summary;
    final profile = ref.watch(authControllerProvider).profile;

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
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          if (summary != null) ...[
            GameCard(
              accentColor: AppColors.xpGold,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    summary.nickname,
                    style: AppTextStyles.display,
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
          const EmptyState(
            icon: Icons.person_rounded,
            title: AppStrings.profileTitle,
            subtitle: AppStrings.profileSubtitle,
            accentColor: AppColors.success,
          ),
        ],
      ),
    );
  }
}
