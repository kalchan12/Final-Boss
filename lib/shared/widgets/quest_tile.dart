import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/quests/domain/daily_quest.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:flutter/material.dart';

/// Displays one daily quest row with icon, progress count, XP reward, and checkmark.
class QuestTile extends StatelessWidget {
  const QuestTile({
    super.key,
    required this.quest,
  });

  final DailyQuest quest;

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

    return GameCard(
      accentColor: accent,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: accent.withValues(alpha: 0.18),
            child: Icon(
              quest.completed ? Icons.check_rounded : icon,
              size: 18,
              color: accent,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.body),
                const SizedBox(height: 2),
                Text(
                  '${quest.progress} / ${quest.target}',
                  style: AppTextStyles.caption.copyWith(
                    color: p.textMid,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          Chip(
            label: Text(
              '+${quest.xp} XP',
              style: AppTextStyles.caption.copyWith(
                color: p.xpGold,
                fontWeight: FontWeight.w800,
              ),
            ),
            backgroundColor: p.xpGold.withValues(alpha: 0.14),
            side: BorderSide.none,
          ),
        ],
      ),
    );
  }
}
