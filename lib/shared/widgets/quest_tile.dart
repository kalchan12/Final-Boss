import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/quests/domain/daily_quest.dart';
import 'package:final_boss/shared/widgets/app_icon_badge.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:flutter/material.dart';

/// Displays one daily quest row with icon badge, progress bar, and XP pill.
class QuestTile extends StatelessWidget {
  const QuestTile({
    super.key,
    required this.quest,
    this.grouped = false,
  });

  final DailyQuest quest;
  final bool grouped;

  @override
  Widget build(BuildContext context) {
    final (title, icon) = switch (quest.kind) {
      'first_block' => (AppStrings.questWarmUpTitle, Icons.bolt_rounded),
      'submit_one' => (
        AppStrings.questProofTitle,
        Icons.camera_alt_rounded,
      ),
      _ => (
        quest.planTomorrowMode
            ? AppStrings.questPlanTomorrowTitle
            : AppStrings.questFullHouseTitle,
        Icons.task_alt_rounded,
      ),
    };

    final p = context.palette;
    final accent = quest.completed ? p.success : p.primary;
    final safeTarget = quest.target <= 0 ? 1 : quest.target;
    final ratio = (quest.progress / safeTarget).clamp(0.0, 1.0);

    final row = Row(
      children: [
        AppIconBadge(
          icon: quest.completed ? Icons.check_rounded : icon,
          color: accent,
          size: grouped ? 30 : 38,
          iconSize: grouped ? 16 : 18,
          filled: quest.completed,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: (grouped ? AppTextStyles.caption : AppTextStyles.body)
                    .copyWith(
                      color: p.textHigh,
                      fontWeight: FontWeight.w700,
                    ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 3),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.chip),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: grouped ? 5 : 6,
                        backgroundColor: p.surfaceHigh,
                        valueColor: AlwaysStoppedAnimation<Color>(accent),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    '${quest.progress} / ${quest.target}',
                    style: AppTextStyles.caption.copyWith(
                      color: p.textMid,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          '+${quest.xp} XP',
          style: AppTextStyles.statNumber.copyWith(
            fontSize: grouped ? 13 : 14,
            color: quest.completed ? p.success : p.xpGold,
          ),
        ),
      ],
    );

    if (grouped) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: row,
      );
    }

    return GameCard(
      accentColor: accent,
      style: quest.completed ? GameCardStyle.tonal : GameCardStyle.standard,
      accentPlacement: GameCardAccent.leftBar,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: row,
    );
  }
}
