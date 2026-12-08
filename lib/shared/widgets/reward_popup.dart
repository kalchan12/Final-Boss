import 'package:confetti/confetti.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/core/utils/app_feedback.dart';
import 'package:final_boss/features/checkin/domain/checkin_models.dart';
import 'package:final_boss/features/profile/domain/level_titles.dart';
import 'package:final_boss/shared/widgets/big_button.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/streak_flame.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Celebration dialog shown after completing a study session.
class RewardPopup extends StatefulWidget {
  const RewardPopup({
    super.key,
    required this.summary,
  });

  final CheckInCompletionSummary summary;

  static Future<void> show(
    BuildContext context,
    CheckInCompletionSummary summary,
  ) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => RewardPopup(summary: summary),
    );
  }

  @override
  State<RewardPopup> createState() => _RewardPopupState();
}

class _RewardPopupState extends State<RewardPopup> {
  late final ConfettiController _confettiController;
  bool _playedEffects = false;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 2),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_playedEffects) return;
    _playedEffects = true;

    AppFeedback.celebrate(
      levelUp: widget.summary.levelUp,
      soundEnabled: AppFeedback.readSoundEnabled(context),
    );

    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (!reduceMotion && widget.summary.xpGained > 0) {
      _confettiController.play();
    }
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.summary;
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(AppSpacing.lg),
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          GameCard(
            accentColor: s.levelUp ? AppColors.xpGold : AppColors.success,
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  s.levelUp
                      ? Icons.workspace_premium_rounded
                      : Icons.bolt_rounded,
                  size: 56,
                  color: AppColors.xpGold,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  s.levelUp
                      ? '${AppStrings.levelUpBanner} ${AppStrings.levelPrefix} ${s.level}'
                      : AppStrings.sessionCompleteTitle,
                  style: AppTextStyles.title,
                  textAlign: TextAlign.center,
                ),
                if (s.levelUp) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Chip(
                    label: Text(
                      'Rank: ${LevelTitles.titleForLevel(s.level)}',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.xpGold,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    backgroundColor: AppColors.xpGold.withValues(alpha: 0.18),
                    side: BorderSide.none,
                  )
                      .animate(target: reduceMotion ? 0 : 1)
                      .scale(duration: 350.ms, curve: Curves.easeOutBack),
                ],
                const SizedBox(height: AppSpacing.md),
                TweenAnimationBuilder<int>(
                  tween: IntTween(begin: 0, end: s.xpGained),
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 600),
                  builder: (context, value, _) {
                    return Text(
                      '+$value XP',
                      style: AppTextStyles.display.copyWith(
                        color: AppColors.xpGold,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                StreakFlame(streakDays: s.streak, freezes: s.freezes),
                if (s.freezeEarned) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    AppStrings.freezeEarnedNotice,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.info,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                BigButton(
                  label: AppStrings.awesomeButton,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          IgnorePointer(
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              colors: const [
                AppColors.xpGold,
                AppColors.primary,
                AppColors.success,
                AppColors.flame,
              ],
            ),
          ),
        ],
      ),
    );
  }
}
