import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/shared/widgets/app_icon_badge.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:flutter/material.dart';

/// Displays the daily mystery chest state (locked, ready to open, or opened).
class MysteryChestCard extends StatelessWidget {
  const MysteryChestCard({
    super.key,
    required this.ready,
    required this.opened,
    required this.isOpening,
    required this.onOpen,
  });

  final bool ready;
  final bool opened;
  final bool isOpening;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final accent = opened ? p.success : (ready ? p.xpGold : p.textMid);
    final isReady = ready && !opened;

    return GameCard(
      accentColor: accent,
      style: isReady
          ? GameCardStyle.spotlight
          : (opened ? GameCardStyle.tonal : GameCardStyle.standard),
      child: Row(
        children: [
          AppIconBadge(
            icon: opened
                ? Icons.inventory_2_rounded
                : (isReady
                      ? Icons.auto_awesome_rounded
                      : Icons.card_giftcard_rounded),
            color: accent,
            size: 46,
            iconSize: 22,
            filled: isReady,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.chestTitle,
                  style: AppTextStyles.subtitle.copyWith(
                    color: isReady ? p.xpGold : p.textHigh,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  opened
                      ? AppStrings.chestOpenedLabel
                      : AppStrings.chestLockedHint,
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
          if (isReady) ...[
            const SizedBox(width: AppSpacing.sm),
            FilledButton(
              onPressed: isOpening ? null : onOpen,
              style: FilledButton.styleFrom(
                backgroundColor: p.xpGold,
                foregroundColor: p.onXpGold,
              ),
              child: const Text(AppStrings.chestOpenButton),
            ),
          ] else if (opened) ...[
            const SizedBox(width: AppSpacing.sm),
            StatusPill(
              label: AppStrings.statusApproved,
              color: p.success,
              icon: Icons.check_rounded,
            ),
          ],
        ],
      ),
    );
  }
}
