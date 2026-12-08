import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:flutter/material.dart';

/// Rounded dark placeholder bar used inside skeleton loaders.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height = 14,
    this.borderRadius = AppRadius.card,
  });

  final double? width;
  final double height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      excludeSemantics: true,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: context.palette.surfaceHigh,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
    );
  }
}

/// Skeleton card resembling a loaded [GameCard] without infinite tickers.
class SkeletonCard extends StatelessWidget {
  const SkeletonCard({super.key, this.lines = 3, this.height});

  final int lines;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: GameCard(
        child: SizedBox(
          height: height,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const SkeletonBox(width: 140, height: 18),
              for (var i = 1; i < lines; i++) ...[
                const SizedBox(height: AppSpacing.sm),
                SkeletonBox(
                  width: i.isOdd ? double.infinity : 200.0,
                  height: 12,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Vertical list of [SkeletonCard] placeholders used while data loads.
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.itemCount = 3, this.linesPerCard = 3});

  final int itemCount;
  final int linesPerCard;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.lg),
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: itemCount,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (_, _) => SkeletonCard(lines: linesPerCard),
    );
  }
}
