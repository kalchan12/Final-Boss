import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';

/// Accent treatment style for [GameCard].
enum GameCardAccent {
  /// Soft top highlight tint and fading rim glow.
  topGlow,

  /// Crisp vertical accent pill along the leading edge.
  leftBar,

  /// Richer radial halo sheen reserved for hero HUD and featured cards.
  halo,

  /// Clean tonal card with hairline border only.
  none,
}

/// Sculpted HUD card with subtle tonal depth, crisp rim border, and accent craft.
class GameCard extends StatelessWidget {
  const GameCard({
    super.key,
    required this.child,
    this.accentColor,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.hero = false,
    this.elevated = false,
    this.onTap,
    this.accentPlacement,
  });

  final Widget child;
  final Color? accentColor;
  final EdgeInsetsGeometry padding;
  final bool hero;
  final bool elevated;
  final VoidCallback? onTap;
  final GameCardAccent? accentPlacement;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isDark = p.brightness == Brightness.dark;
    final accent = accentColor;
    final mode = accent == null
        ? GameCardAccent.none
        : (accentPlacement ??
              (hero ? GameCardAccent.halo : GameCardAccent.topGlow));

    final baseSurface = elevated ? p.surfaceHigh : p.surface;
    final borderColor = accent == null
        ? p.border
        : Color.lerp(
            p.border,
            accent,
            hero ? (isDark ? 0.52 : 0.36) : (isDark ? 0.30 : 0.22),
          )!;

    final topTint = accent == null
        ? baseSurface
        : Color.lerp(
            hero ? p.surfaceHigh : baseSurface,
            accent,
            hero ? (isDark ? 0.16 : 0.08) : (isDark ? 0.08 : 0.045),
          )!;

    final gradient = accent == null
        ? null
        : LinearGradient(
            begin: hero ? Alignment.topLeft : Alignment.topCenter,
            end: hero ? Alignment.bottomRight : Alignment.bottomCenter,
            colors: [
              topTint,
              baseSurface,
            ],
            stops: hero ? const [0.0, 0.85] : const [0.0, 0.52],
          );

    final shadows = <BoxShadow>[
      if (!isDark)
        BoxShadow(
          color: p.textHigh.withValues(alpha: hero ? 0.06 : 0.04),
          blurRadius: hero ? 18 : 12,
          offset: Offset(0, hero ? 6 : 4),
        ),
      if (hero && accent != null)
        BoxShadow(
          color: accent.withValues(alpha: isDark ? 0.16 : 0.10),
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

    return Container(
      decoration: BoxDecoration(
        color: gradient == null ? baseSurface : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: borderColor, width: hero ? 1.25 : 1),
        boxShadow: shadows.isEmpty ? null : shadows,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.card - 1),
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
                      width: 128,
                      height: 128,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            accent.withValues(alpha: isDark ? 0.16 : 0.10),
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
