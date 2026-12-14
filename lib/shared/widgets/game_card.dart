import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';

/// Visual hierarchy role for [GameCard] to avoid uniform "card fatigue".
enum GameCardStyle {
  /// Clean bordered container for standard data & settings blocks.
  standard,

  /// Tactile active card with crisp rim + solid 3px bottom lip for actionable tasks.
  action,

  /// Vivid gradient hero surface reserved for featured banners and rewards.
  spotlight,

  /// Quiet borderless tonal surface (`surfaceHigh`) for completed or secondary items.
  tonal,
}

/// Accent treatment style for [GameCard].
enum GameCardAccent {
  /// Soft top highlight tint and fading rim glow.
  topGlow,

  /// Crisp vertical accent pill along the leading edge.
  leftBar,

  /// Richer radial halo sheen reserved for hero HUD and featured cards.
  halo,

  /// Clean surface with no extra accent bar.
  none,
}

/// Sculpted HUD card supporting clear visual roles ([GameCardStyle]).
class GameCard extends StatelessWidget {
  const GameCard({
    super.key,
    required this.child,
    this.accentColor,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.hero = false,
    this.elevated = false,
    this.style = GameCardStyle.standard,
    this.onTap,
    this.accentPlacement,
  });

  final Widget child;
  final Color? accentColor;
  final EdgeInsetsGeometry padding;
  final bool hero;
  final bool elevated;
  final GameCardStyle style;
  final VoidCallback? onTap;
  final GameCardAccent? accentPlacement;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isDark = p.brightness == Brightness.dark;
    final accent = accentColor;
    final isTonal = style == GameCardStyle.tonal;
    final isAction = style == GameCardStyle.action;
    final isSpotlight = style == GameCardStyle.spotlight;
    final effectiveHero = hero || isSpotlight;

    final mode = isTonal
        ? GameCardAccent.none
        : (accent == null
              ? GameCardAccent.none
              : (accentPlacement ??
                    (effectiveHero
                        ? GameCardAccent.halo
                        : GameCardAccent.topGlow)));

    final baseSurface = (elevated || isTonal) ? p.surfaceHigh : p.surface;

    final Color? borderColor;
    if (isTonal) {
      borderColor = null;
    } else if (accent == null) {
      borderColor = p.border;
    } else {
      final weight = isSpotlight
          ? (isDark ? 0.68 : 0.45)
          : isAction
          ? (isDark ? 0.55 : 0.42)
          : (effectiveHero ? (isDark ? 0.52 : 0.36) : (isDark ? 0.30 : 0.22));
      borderColor = Color.lerp(p.border, accent, weight)!;
    }

    Gradient? gradient;
    if (!isTonal && accent != null) {
      if (isSpotlight) {
        final top = Color.lerp(
          p.surfaceHigh,
          accent,
          isDark ? 0.28 : 0.16,
        )!;
        final bottom = Color.lerp(
          p.surface,
          accent,
          isDark ? 0.12 : 0.06,
        )!;
        gradient = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [top, bottom],
        );
      } else {
        final topTint = Color.lerp(
          effectiveHero ? p.surfaceHigh : baseSurface,
          accent,
          effectiveHero ? (isDark ? 0.16 : 0.08) : (isDark ? 0.08 : 0.045),
        )!;
        gradient = LinearGradient(
          begin: effectiveHero ? Alignment.topLeft : Alignment.topCenter,
          end: effectiveHero ? Alignment.bottomRight : Alignment.bottomCenter,
          colors: [topTint, baseSurface],
          stops: effectiveHero ? const [0.0, 0.85] : const [0.0, 0.52],
        );
      }
    }

    final lipColor = (accent ?? p.border).withValues(
      alpha: isDark ? 0.45 : 0.28,
    );

    final shadows = <BoxShadow>[
      if (isAction || isSpotlight)
        BoxShadow(
          color: lipColor,
          blurRadius: 0,
          offset: const Offset(0, 3),
        ),
      if (!isTonal && !isDark)
        BoxShadow(
          color: p.textHigh.withValues(alpha: effectiveHero ? 0.06 : 0.04),
          blurRadius: effectiveHero ? 18 : 12,
          offset: Offset(0, effectiveHero ? 6 : 4),
        ),
      if (effectiveHero && accent != null)
        BoxShadow(
          color: accent.withValues(alpha: isDark ? 0.18 : 0.12),
          blurRadius: 20,
          spreadRadius: -4,
          offset: const Offset(0, 6),
        ),
    ];

    Widget content = Padding(padding: padding, child: child);
    if (onTap != null) {
      content = InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: content,
      );
    }

    final borderWidth = (effectiveHero || isAction) ? 1.5 : 1.0;

    return Container(
      decoration: BoxDecoration(
        color: gradient == null ? baseSurface : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: borderColor == null
            ? null
            : Border.all(color: borderColor, width: borderWidth),
        boxShadow: shadows.isEmpty ? null : shadows,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(
          borderColor == null ? AppRadius.card : AppRadius.card - 1,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Stack(
            children: [
              if (mode == GameCardAccent.halo && accent != null)
                Positioned(
                  top: -36,
                  right: -28,
                  child: IgnorePointer(
                    child: Container(
                      width: 136,
                      height: 136,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            accent.withValues(
                              alpha: isSpotlight
                                  ? (isDark ? 0.26 : 0.18)
                                  : (isDark ? 0.16 : 0.10),
                            ),
                            accent.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              if (mode == GameCardAccent.topGlow && accent != null)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: Container(
                      height: 2.5,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            accent.withValues(alpha: 0.0),
                            accent.withValues(alpha: isDark ? 0.90 : 0.78),
                            accent.withValues(alpha: isDark ? 0.30 : 0.22),
                            accent.withValues(alpha: 0.0),
                          ],
                          stops: const [0.0, 0.22, 0.72, 1.0],
                        ),
                      ),
                    ),
                  ),
                ),
              if (mode == GameCardAccent.halo && accent != null)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: Container(
                      height: 3,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            accent.withValues(alpha: isDark ? 0.95 : 0.85),
                            accent.withValues(alpha: isDark ? 0.45 : 0.30),
                            accent.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              if (mode == GameCardAccent.leftBar && accent != null)
                Positioned(
                  top: AppSpacing.md,
                  bottom: AppSpacing.md,
                  left: 0,
                  child: IgnorePointer(
                    child: Container(
                      width: 3.5,
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius: const BorderRadius.horizontal(
                          right: Radius.circular(AppRadius.chip),
                        ),
                      ),
                    ),
                  ),
                ),
              content,
            ],
          ),
        ),
      ),
    );
  }
}
