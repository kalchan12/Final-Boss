import 'dart:typed_data';

import 'package:final_boss/core/router/app_router.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/core/utils/app_feedback.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/home/presentation/home_providers.dart';
import 'package:final_boss/features/profile/domain/level_titles.dart';
import 'package:final_boss/features/profile/presentation/badges_grid.dart';
import 'package:final_boss/features/profile/presentation/profile_providers.dart';
import 'package:final_boss/features/submissions/presentation/submissions_providers.dart';
import 'package:final_boss/shared/widgets/app_icon_badge.dart';
import 'package:final_boss/shared/widgets/error_state.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/quest_score_card.dart';
import 'package:final_boss/shared/widgets/responsive_layout.dart';
import 'package:final_boss/shared/widgets/skeleton_box.dart';
import 'package:final_boss/shared/widgets/theme_selector_card.dart';
import 'package:final_boss/shared/widgets/user_avatar.dart';
import 'package:final_boss/shared/widgets/xp_bar.dart';
import 'package:final_boss/shared/widgets/xp_history_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

/// Minimal, elegant Student Profile with airy cards and concise copy.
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

            final avatarPath = profile?.avatarPath;
            final heroCard = summary == null
                ? null
                : _ProfileHeroCard(
                    nickname: summary.nickname,
                    displayName: profile?.displayName,
                    avatarPath: avatarPath,
                    onTapAvatar: () => _openAvatarSheet(
                      context,
                      ref,
                      hasAvatar: avatarPath != null && avatarPath.isNotEmpty,
                    ),
                    level: summary.level,
                    totalXp: summary.totalXp,
                    levelStartXp: summary.levelStartXp,
                    nextLevelXp: summary.nextLevelXp,
                    streak: summary.streak,
                    longestStreak: summary.longestStreak,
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
              accentPlacement: GameCardAccent.none,
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _ProfileActionTile(
                    icon: Icons.quiz_rounded,
                    color: p.primary,
                    title: AppStrings.practiceCardTitle,
                    onTap: () => context.push(AppRoutes.studentPractice),
                  ),
                  Divider(height: 1, color: p.border),
                  _ProfileActionTile(
                    icon: Icons.shield_rounded,
                    color: p.info,
                    title: AppStrings.gameLockSetupTitle,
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
                      title: Text(
                        AppStrings.soundEffectsTitle,
                        style: AppTextStyles.body.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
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
                  const SizedBox(height: AppSpacing.md),
                ],
                toolsAndPrefsCard,
                const SizedBox(height: AppSpacing.md),
                const ThemeSelectorCard(),
              ],
              rightChildren: [
                questScoreCard,
                const SizedBox(height: AppSpacing.md),
                badgesCard,
                const SizedBox(height: AppSpacing.md),
                xpHistoryCard,
              ],
              mobileChildren: [
                if (heroCard != null) ...[
                  heroCard,
                  const SizedBox(height: AppSpacing.md),
                ],
                questScoreCard,
                const SizedBox(height: AppSpacing.md),
                toolsAndPrefsCard,
                const SizedBox(height: AppSpacing.md),
                badgesCard,
                const SizedBox(height: AppSpacing.md),
                xpHistoryCard,
                const SizedBox(height: AppSpacing.md),
                const ThemeSelectorCard(),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _openAvatarSheet(
    BuildContext context,
    WidgetRef ref, {
    required bool hasAvatar,
  }) async {
    final p = context.palette;
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text(AppStrings.pickGalleryButton),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _pickAndSaveAvatar(context, ref, ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text(AppStrings.takePhotoTooltip),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _pickAndSaveAvatar(context, ref, ImageSource.camera);
                },
              ),
              if (hasAvatar)
                ListTile(
                  leading: Icon(Icons.delete_outline_rounded, color: p.danger),
                  title: Text(
                    AppStrings.removePhotoButton,
                    style: TextStyle(color: p.danger),
                  ),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _saveAvatarBytes(
                      context,
                      ref,
                      null,
                      successMessage: AppStrings.avatarRemovedMessage,
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickAndSaveAvatar(
    BuildContext context,
    WidgetRef ref,
    ImageSource source,
  ) async {
    final picked = await ref
        .read(imageProcessorProvider)
        .pickAndCompress(source);
    if (!context.mounted) return;
    switch (picked) {
      case Failure(:final message):
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      case Success(:final data):
        if (data == null) return;
        await _saveAvatarBytes(
          context,
          ref,
          data.bytes,
          successMessage: AppStrings.avatarUpdatedMessage,
        );
    }
  }

  Future<void> _saveAvatarBytes(
    BuildContext context,
    WidgetRef ref,
    Uint8List? bytes, {
    required String successMessage,
  }) async {
    final result = await ref
        .read(authControllerProvider.notifier)
        .updateMyAvatar(bytes);
    if (!context.mounted) return;
    final message = switch (result) {
      Success() => successMessage,
      Failure(:final message) => message,
    };
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _ProfileHeroCard extends StatelessWidget {
  const _ProfileHeroCard({
    required this.nickname,
    required this.displayName,
    required this.avatarPath,
    required this.onTapAvatar,
    required this.level,
    required this.totalXp,
    required this.levelStartXp,
    required this.nextLevelXp,
    required this.streak,
    required this.longestStreak,
  });

  final String nickname;
  final String? displayName;
  final String? avatarPath;
  final VoidCallback onTapAvatar;
  final int level;
  final int totalXp;
  final int levelStartXp;
  final int nextLevelXp;
  final int streak;
  final int longestStreak;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final rankTitle = LevelTitles.titleForLevel(level);
    final subtitle = displayName != null && displayName!.isNotEmpty
        ? '$displayName · $rankTitle'
        : rankTitle;

    return GameCard(
      accentColor: p.primary,
      hero: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              UserAvatar(
                displayName: nickname,
                avatarPath: avatarPath,
                accentColor: p.primary,
                size: 56,
                borderWidth: 1.5,
                showEditBadge: true,
                onTap: onTapAvatar,
                tooltip: AppStrings.changeAvatarTooltip,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nickname,
                      style: AppTextStyles.title.copyWith(color: p.textHigh),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: AppTextStyles.caption.copyWith(color: p.textMid),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          XpBar(
            level: level,
            currentXp: totalXp,
            levelStartXp: levelStartXp,
            nextLevelXp: nextLevelXp,
          ),
          const SizedBox(height: AppSpacing.md),
          Divider(height: 1, color: p.border),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _StatColumn(
                  value: '$totalXp',
                  label: 'Total XP',
                  color: p.xpGold,
                ),
              ),
              _VerticalHairline(color: p.border),
              Expanded(
                child: _StatColumn(
                  value: '${streak}d',
                  label: 'Streak',
                  color: p.flame,
                ),
              ),
              _VerticalHairline(color: p.border),
              Expanded(
                child: _StatColumn(
                  value: '${longestStreak}d',
                  label: 'Best',
                  color: p.primary,
                ),
              ),
            ],
          ),
        ],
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
    return Container(width: 1, height: 24, color: color);
  }
}

class _ProfileActionTile extends StatelessWidget {
  const _ProfileActionTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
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
      trailing: Icon(Icons.chevron_right_rounded, color: p.textMid),
    );
  }
}
