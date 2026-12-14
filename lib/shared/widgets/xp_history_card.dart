import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/mentor/domain/student_detail_models.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:flutter/material.dart';

/// Shared XP ledger history card reused on Student Profile and Mentor Detail.
class XpHistoryCard extends StatelessWidget {
  const XpHistoryCard({super.key, required this.entries});

  final List<XpHistoryEntry> entries;

  static String formatReason(String rawReason) {
    return switch (rawReason) {
      'checkin' => 'Study check-in',
      'streak_daily' => 'Daily streak bonus',
      'streak_conversion' => 'Streak conversion',
      'submission' => 'Worksheet approved',
      'mock_test' => 'Mock test',
      'quest' => 'Quest / Practice XP',
      'chest' => 'Mystery chest',
      'bonus' => 'Mentor bonus',
      _ => rawReason,
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return GameCard(
      accentColor: palette.xpGold,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(AppStrings.xpHistoryTitle, style: AppTextStyles.subtitle),
          const SizedBox(height: AppSpacing.sm),
          if (entries.isEmpty)
            const Text(AppStrings.noXpHistory, style: AppTextStyles.caption)
          else
            for (final e in entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${formatReason(e.reason)} · ${e.localDay}',
                        style: AppTextStyles.caption,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      '+${e.amount} XP',
                      style: AppTextStyles.statNumber.copyWith(
                        fontSize: 15,
                        color: palette.xpGold,
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
