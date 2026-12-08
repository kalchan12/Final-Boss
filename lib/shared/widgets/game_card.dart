import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';

/// Rounded dark HUD card with an optional colored top accent stripe.
class GameCard extends StatelessWidget {
  const GameCard({
    super.key,
    required this.child,
    this.accentColor,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
  });

  final Widget child;
  final Color? accentColor;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: p.border, width: 1),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (accentColor != null)
              Container(height: 4, color: accentColor),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );
  }
}
