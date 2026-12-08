import 'dart:math' as math;

import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/profile/domain/quest_score.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:flutter/material.dart';

/// Displays the two-part Quest Score ring (Effort + Readiness) and tip line.
class QuestScoreCard extends StatelessWidget {
  const QuestScoreCard({
    super.key,
    required this.score,
  });

  final QuestScore score;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GameCard(
      accentColor: score.isLocked ? p.xpGold : p.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  AppStrings.questScoreLabel,
                  style: AppTextStyles.title,
                ),
              ),
              if (score.isLocked)
                Chip(
                  avatar: Icon(
                    Icons.lock_rounded,
                    size: 16,
                    color: p.xpGold,
                  ),
                  label: Text(
                    AppStrings.questScoreLocked,
                    style: AppTextStyles.caption.copyWith(
                      color: p.xpGold,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  backgroundColor: p.xpGold.withValues(alpha: 0.16),
                  side: BorderSide.none,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              SizedBox(
                width: 112,
                height: 112,
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _QuestScoreRingPainter(
                      effortFraction: (score.effort / 100).clamp(0.0, 0.5),
                      readinessFraction: (score.readiness / 100).clamp(
                        0.0,
                        0.5,
                      ),
                      trackColor: p.surfaceHigh,
                      effortColor: p.primary,
                      readinessColor: p.success,
                    ),
                    child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${score.total}',
                          style: AppTextStyles.display.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const Text('/ 100', style: AppTextStyles.caption),
                      ],
                    ),
                  ),
                ),
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SegmentRow(
                      color: p.primary,
                      label: AppStrings.effortLabel,
                      value: '${score.effort.toStringAsFixed(1)} / 50',
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${AppStrings.consistencyLabel}: ${score.consistencyPts.toStringAsFixed(0)}/20 · '
                      '${AppStrings.streakPtsLabel}: ${score.streakPts.toStringAsFixed(0)}/10 · '
                      '${AppStrings.workPtsLabel}: ${score.workPts.toStringAsFixed(0)}/20',
                      style: AppTextStyles.caption.copyWith(color: p.textMid),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _SegmentRow(
                      color: p.success,
                      label: AppStrings.readinessLabel,
                      value: '${score.readiness.toStringAsFixed(1)} / 50',
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (score.tip.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: p.surfaceHigh,
                borderRadius: BorderRadius.circular(AppRadius.button),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.lightbulb_outline_rounded,
                    size: 18,
                    color: p.info,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      score.tip,
                      style: AppTextStyles.caption.copyWith(color: p.textHigh),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SegmentRow extends StatelessWidget {
  const _SegmentRow({
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        spacing: AppSpacing.xs,
        runSpacing: 2,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(child: Text(label, style: AppTextStyles.subtitle)),
            ],
          ),
          Text(
            value,
            style: AppTextStyles.caption.copyWith(
              color: context.palette.textHigh,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestScoreRingPainter extends CustomPainter {
  _QuestScoreRingPainter({
    required this.effortFraction,
    required this.readinessFraction,
    required this.trackColor,
    required this.effortColor,
    required this.readinessColor,
  });

  final double effortFraction;
  final double readinessFraction;
  final Color trackColor;
  final Color effortColor;
  final Color readinessColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 11.0;
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(strokeWidth / 2);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawArc(arcRect, 0, math.pi * 2, false, trackPaint);

    const startAngle = -math.pi / 2;
    final effortSweep = effortFraction * math.pi * 2;
    final readinessSweep = readinessFraction * math.pi * 2;

    if (effortSweep > 0) {
      final effortPaint = Paint()
        ..color = effortColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(arcRect, startAngle, effortSweep, false, effortPaint);
    }

    if (readinessSweep > 0) {
      final readinessPaint = Paint()
        ..color = readinessColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        arcRect,
        startAngle + effortSweep,
        readinessSweep,
        false,
        readinessPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_QuestScoreRingPainter oldDelegate) =>
      oldDelegate.effortFraction != effortFraction ||
      oldDelegate.readinessFraction != readinessFraction ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.effortColor != effortColor ||
      oldDelegate.readinessColor != readinessColor;
}
