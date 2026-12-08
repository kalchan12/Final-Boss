import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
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
    final accent = opened
        ? AppColors.success
        : (ready ? AppColors.xpGold : AppColors.textMid);

    return GameCard(
      accentColor: accent,
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: accent.withValues(alpha: 0.18),
            child: Icon(
              opened ? Icons.inventory_2_outlined : Icons.card_giftcard_rounded,
              color: accent,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(AppStrings.chestTitle, style: AppTextStyles.subtitle),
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
          if (ready && !opened) ...[
            const SizedBox(width: AppSpacing.sm),
            FilledButton(
              onPressed: isOpening ? null : onOpen,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.xpGold,
                foregroundColor: AppColors.bg,
              ),
              child: const Text(AppStrings.chestOpenButton),
            ),
          ],
        ],
      ),
    );
  }
}
