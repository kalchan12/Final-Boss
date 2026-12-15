import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/mentor/domain/student_detail_models.dart';
import 'package:final_boss/shared/widgets/app_icon_badge.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:flutter/material.dart';

/// Clean, compact XP ledger history card with collapsible full view.
class XpHistoryCard extends StatefulWidget {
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
  State<XpHistoryCard> createState() => _XpHistoryCardState();
}

class _XpHistoryCardState extends State<XpHistoryCard> {
  static const int _compactCount = 3;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final entries = widget.entries;
    final visible = _expanded || entries.length <= _compactCount
        ? entries
        : entries.take(_compactCount).toList();

    return GameCard(
      accentPlacement: GameCardAccent.none,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: AppStrings.xpHistoryTitle,
            icon: Icons.history_rounded,
            accent: p.xpGold,
            trailing: entries.length > _compactCount
                ? TextButton(
                    onPressed: () => setState(() => _expanded = !_expanded),
                    child: Text(_expanded ? 'Show less' : 'All (${entries.length})'),
                  )
                : null,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (entries.isEmpty)
            const Text(AppStrings.noXpHistory, style: AppTextStyles.caption)
          else
            for (var i = 0; i < visible.length; i++) ...[
              if (i > 0) Divider(height: AppSpacing.md, color: p.border),
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: p.xpGold,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      '${XpHistoryCard.formatReason(visible[i].reason)} · '
                      '${visible[i].localDay}',
                      style: AppTextStyles.caption.copyWith(
                        color: p.textHigh,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    '+${visible[i].amount} XP',
                    style: AppTextStyles.statNumber.copyWith(
                      fontSize: 14,
                      color: p.xpGold,
                    ),
                  ),
                ],
              ),
            ],
        ],
      ),
    );
  }
}
