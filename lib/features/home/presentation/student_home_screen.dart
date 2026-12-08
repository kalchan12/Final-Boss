import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/shared/widgets/empty_state.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/streak_flame.dart';
import 'package:final_boss/shared/widgets/xp_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Phase 0 student Home HUD placeholder showcasing reusable tokens and widgets.
class StudentHomeScreen extends ConsumerWidget {
  const StudentHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.studentHomeTitle),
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
        children: const [
          GameCard(
            accentColor: AppColors.xpGold,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppStrings.appName, style: AppTextStyles.title),
                SizedBox(height: AppSpacing.md),
                XpBar(level: 1, currentXp: 0, nextLevelXp: 50),
                SizedBox(height: AppSpacing.md),
                StreakFlame(streakDays: 0, freezes: 0),
              ],
            ),
          ),
          SizedBox(height: AppSpacing.lg),
          EmptyState(
            icon: Icons.bolt_rounded,
            title: AppStrings.studentHomeTitle,
            subtitle: AppStrings.studentHomeSubtitle,
          ),
        ],
      ),
    );
  }
}
