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
    this.grouped = false,
  });

  final bool ready;
  final bool opened;
  final bool isOpening;
  final VoidCallback? onOpen;
  final bool grouped;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final accent = opened ? p.success : (ready ? p.xpGold : p.textMid);
    final isReady = ready && !opened;

    final row = Row(
      children: [
        AppIconBadge(
          icon: opened
              ? Icons.inventory_2_rounded
              : (isReady
                    ? Icons.auto_awesome_rounded
                    : Icons.card_giftcard_rounded),
          color: accent,
          size: grouped ? 34 : 46,
          iconSize: grouped ? 17 : 22,
          filled: isReady,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppStrings.chestTitle,
                style: (grouped ? AppTextStyles.caption : AppTextStyles.subtitle)
                    .copyWith(
                      color: isReady ? p.xpGold : p.textHigh,
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                opened ? AppStrings.chestOpenedLabel : AppStrings.chestLockedHint,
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
              minimumSize: grouped ? const Size(0, 36) : null,
              padding: grouped
                  ? const EdgeInsets.symmetric(horizontal: AppSpacing.md)
                  : null,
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
    );

    if (grouped) {
      return Container(
        padding: EdgeInsets.symmetric(
          horizontal: isReady ? AppSpacing.sm : 0,
          vertical: AppSpacing.sm,
        ),
        decoration: isReady
            ? BoxDecoration(
                color: p.xpGold.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppRadius.card),
              )
            : null,
        child: row,
      );
    }

    return GameCard(
      accentColor: accent,
      style: isReady
          ? GameCardStyle.spotlight
          : (opened ? GameCardStyle.tonal : GameCardStyle.standard),
      child: row,
    );
  }
}
