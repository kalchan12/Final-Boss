import 'dart:math' as math;

import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/profile/domain/quest_score.dart';
import 'package:final_boss/shared/widgets/app_icon_badge.dart';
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
      accentPlacement: GameCardAccent.none,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  AppStrings.questScoreLabel,
                  style: AppTextStyles.subtitle,
                ),
              ),
              if (score.isLocked)
                StatusPill(
                  label: AppStrings.questScoreLocked,
                  icon: Icons.lock_rounded,
                  color: p.xpGold,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              SizedBox(
                width: 96,
                height: 96,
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
                          Text(
                            '/ 100',
                            style: AppTextStyles.caption.copyWith(
                              color: p.textMid,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SegmentMeter(
                      color: p.primary,
                      label: AppStrings.effortLabel,
                      points: score.effort,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _SegmentMeter(
                      color: p.success,
                      label: AppStrings.readinessLabel,
                      points: score.readiness,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (score.tip.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Divider(height: 1, color: p.border),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Icon(
                  Icons.lightbulb_outline_rounded,
                  size: 16,
                  color: p.info,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    score.tip,
                    style: AppTextStyles.caption.copyWith(color: p.textMid),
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

class _SegmentMeter extends StatelessWidget {
  const _SegmentMeter({
    required this.color,
    required this.label,
    required this.points,
  });

  final Color color;
  final String label;
  final double points;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final ratio = (points / 50.0).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.caption.copyWith(
                  color: p.textHigh,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              '${points.toStringAsFixed(0)} / 50',
              style: AppTextStyles.caption.copyWith(
                color: p.textMid,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.chip),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 6,
            backgroundColor: p.surfaceHigh,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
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
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 7;
    const stroke = 9.0;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawCircle(center, radius, trackPaint);

    final rect = Rect.fromCircle(center: center, radius: radius);
    const startAngle = -math.pi / 2;

    if (effortFraction > 0) {
      final effortPaint = Paint()
        ..color = effortColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        rect,
        startAngle,
        2 * math.pi * effortFraction,
        false,
        effortPaint,
      );
    }

    if (readinessFraction > 0) {
      final readinessPaint = Paint()
        ..color = readinessColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        rect,
        startAngle + 2 * math.pi * effortFraction,
        2 * math.pi * readinessFraction,
        false,
        readinessPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _QuestScoreRingPainter oldDelegate) {
    return oldDelegate.effortFraction != effortFraction ||
        oldDelegate.readinessFraction != readinessFraction ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.effortColor != effortColor ||
        oldDelegate.readinessColor != readinessColor;
  }
}
