import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/mentor/domain/mock_test_models.dart';
import 'package:final_boss/features/mentor/domain/student_detail_models.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:flutter/material.dart';

/// 14-day adherence heatmap grid for a student.
class AdherenceHeatmapCard extends StatelessWidget {
  const AdherenceHeatmapCard({super.key, required this.days});

  final List<AdherenceDay> days;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GameCard(
      accentPlacement: GameCardAccent.none,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            AppStrings.adherence14Title,
            style: AppTextStyles.subtitle,
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final d in days)
                Tooltip(
                  message: '${d.date}: ${d.done}/${d.planned}',
                  child: Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _colorFor(d, p),
                      borderRadius: BorderRadius.circular(AppRadius.card),
                    ),
                    child: Text(
                      d.date.split('-').last,
                      style: AppTextStyles.caption.copyWith(
                        color: p.textHigh,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Color _colorFor(AdherenceDay d, AppPalette p) {
    if (d.planned == 0 && d.done == 0) return p.surfaceHigh;
    if (d.done == 0) return p.danger.withValues(alpha: 0.45);
    if (d.done >= d.planned) return p.success.withValues(alpha: 0.55);
    return p.xpGold.withValues(alpha: 0.45);
  }
}

/// Simple chronological line chart for mock test percentage scores.
class MockScoreChartCard extends StatelessWidget {
  const MockScoreChartCard({super.key, required this.mocks});

  final List<MockTest> mocks;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final chronological = mocks.reversed.toList();

    return GameCard(
      accentPlacement: GameCardAccent.none,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(AppStrings.mockTrendTitle, style: AppTextStyles.subtitle),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 110,
            width: double.infinity,
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _MockChartPainter(
                  chronological,
                  gridColor: p.surfaceHigh,
                  lineColor: p.info,
                  dotColor: p.xpGold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MockChartPainter extends CustomPainter {
  _MockChartPainter(
    this.mocks, {
    required this.gridColor,
    required this.lineColor,
    required this.dotColor,
  });

  final List<MockTest> mocks;
  final Color gridColor;
  final Color lineColor;
  final Color dotColor;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    for (final frac in [0.0, 0.5, 1.0]) {
      final y = size.height * frac;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    if (mocks.isEmpty) return;

    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final dotPaint = Paint()..color = dotColor;

    final points = <Offset>[];
    for (var i = 0; i < mocks.length; i++) {
      final x = mocks.length == 1
          ? size.width / 2
          : (i / (mocks.length - 1)) * (size.width - 16) + 8;
      final pct = mocks[i].scorePct.clamp(0.0, 100.0) / 100.0;
      final y = size.height - (pct * (size.height - 16) + 8);
      points.add(Offset(x, y));
    }

    if (points.length >= 2) {
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (var i = 1; i < points.length; i++) {
        path.lineTo(points[i].dx, points[i].dy);
      }
      canvas.drawPath(path, linePaint);
    }

    for (final pt in points) {
      canvas.drawCircle(pt, 5, dotPaint);
    }
  }

  @override
  bool shouldRepaint(_MockChartPainter oldDelegate) =>
      oldDelegate.mocks != mocks ||
      oldDelegate.gridColor != gridColor ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.dotColor != dotColor;
}
