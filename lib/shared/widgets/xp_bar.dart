import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';

/// Displays the student's level badge and animated XP progress toward the next level.
class XpBar extends StatelessWidget {
  const XpBar({
    super.key,
    required this.level,
    required this.currentXp,
    required this.nextLevelXp,
    this.levelStartXp = 0,
  });

  final int level;
  final int currentXp;
  final int nextLevelXp;
  final int levelStartXp;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isDark = p.brightness == Brightness.dark;
    final span = nextLevelXp - levelStartXp;
    final targetProgress = span > 0
        ? ((currentXp - levelStartXp) / span).clamp(0.0, 1.0)
        : 0.0;
    final percent = (targetProgress * 100).round();
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                p.xpGold,
                Color.lerp(p.xpGold, p.flame, 0.22)!,
              ],
            ),
            borderRadius: BorderRadius.circular(AppRadius.chip),
            boxShadow: [
              BoxShadow(
                color: p.xpGold.withValues(alpha: isDark ? 0.28 : 0.18),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.stars_rounded, size: 15, color: p.onXpGold),
              const SizedBox(width: AppSpacing.xs),
              Text(
                '${AppStrings.levelPrefix} $level',
                style: AppTextStyles.caption.copyWith(
                  color: p.onXpGold,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: p.surfaceHigh,
                  borderRadius: BorderRadius.circular(AppRadius.chip),
                  border: Border.all(
                    color: p.border.withValues(alpha: 0.7),
                    width: 1,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.chip),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: targetProgress),
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 500),
                    curve: Curves.easeOutCubic,
                    builder: (context, animatedValue, _) {
                      return LinearProgressIndicator(
                        value: animatedValue,
                        minHeight: 10,
                        backgroundColor: Colors.transparent,
                        valueColor: AlwaysStoppedAnimation<Color>(p.xpGold),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '$currentXp / $nextLevelXp XP',
                      style: AppTextStyles.caption.copyWith(
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  Text(
                    '$percent%',
                    style: AppTextStyles.caption.copyWith(
                      color: p.xpGold,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
