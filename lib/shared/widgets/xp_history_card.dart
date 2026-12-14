import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/mentor/domain/student_detail_models.dart';
import 'package:final_boss/shared/widgets/app_icon_badge.dart';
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

  static IconData _iconForReason(String rawReason) {
    return switch (rawReason) {
      'checkin' => Icons.timer_rounded,
      'streak_daily' || 'streak_conversion' => Icons.local_fire_department_rounded,
      'submission' => Icons.verified_rounded,
      'mock_test' => Icons.assessment_rounded,
      'quest' => Icons.quiz_rounded,
      'chest' => Icons.card_giftcard_rounded,
      'bonus' => Icons.bolt_rounded,
      _ => Icons.stars_rounded,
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
          SectionHeader(
            title: AppStrings.xpHistoryTitle,
            icon: Icons.history_rounded,
            accent: palette.xpGold,
          ),
          const SizedBox(height: AppSpacing.md),
          if (entries.isEmpty)
            const Text(AppStrings.noXpHistory, style: AppTextStyles.caption)
          else
            for (var i = 0; i < entries.length; i++) ...[
              if (i > 0) Divider(height: AppSpacing.md, color: palette.border),
              Row(
                children: [
                  AppIconBadge(
                    icon: _iconForReason(entries[i].reason),
                    color: palette.xpGold,
                    size: 32,
                    iconSize: 16,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      '${formatReason(entries[i].reason)} · '
                      '${entries[i].localDay}',
                      style: AppTextStyles.body.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  StatusPill(
                    label: '+${entries[i].amount} XP',
                    color: palette.xpGold,
                  ),
                ],
              ),
            ],
        ],
      ),
    );
  }
}
