import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';

/// Social-media-grade saturated spotlight card for dashboard hero banners.
///
/// Renders a layered radial aura, diagonal sheen, tilted watermark emblem,
/// luminous top rim, and solid bottom accent lip while preserving >= 4.5:1
/// contrast across Navy Dark, Clean Light, and Pinkish themes.
class FeaturedSpotlightCard extends StatelessWidget {
  const FeaturedSpotlightCard({
    super.key,
    required this.accent,
    this.secondaryAccent,
    required this.watermarkIcon,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
  });

  final Color accent;
  final Color? secondaryAccent;
  final IconData watermarkIcon;
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isDark = p.brightness == Brightness.dark;
    final isPinkish = !isDark && p.primary.r > 0.65 && p.primary.b < 0.5;
    final second = secondaryAccent ?? p.info;

    // Deep editorial canvas tuned to the active theme family so white/bright
    // typography pops cleanly above 7:1 contrast in every preset.
    final canvasTop = isDark
        ? Color.lerp(p.surfaceHigh, accent, 0.34)!
        : isPinkish
        ? Color.lerp(const Color(0xFF3A1228), accent, 0.32)!
        : Color.lerp(const Color(0xFF10204A), accent, 0.34)!;
    final canvasBottom = isDark
        ? Color.lerp(p.surface, second, 0.16)!
        : isPinkish
        ? Color.lerp(const Color(0xFF210917), second, 0.16)!
        : Color.lerp(const Color(0xFF0A132C), second, 0.16)!;

    final brightAccent = brighten(accent);
    final borderColor = brightAccent.withValues(alpha: isDark ? 0.55 : 0.48);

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
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [canvasTop, canvasBottom],
        ),
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: borderColor, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: isDark ? 0.42 : 0.30),
            blurRadius: 0,
            offset: const Offset(0, 3),
          ),
          BoxShadow(
            color: accent.withValues(alpha: isDark ? 0.24 : 0.16),
            blurRadius: 22,
            spreadRadius: -4,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.card - 1),
        child: Material(
          type: MaterialType.transparency,
          child: Stack(
            children: [
              // Primary top-right radial aura bloom.
              Positioned(
                top: -42,
                right: -32,
                child: IgnorePointer(
                  child: Container(
                    width: 170,
                    height: 170,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          brightAccent.withValues(alpha: 0.34),
                          brightAccent.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // Secondary lower-left ambient glow.
              Positioned(
                bottom: -56,
                left: -38,
                child: IgnorePointer(
                  child: Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          brighten(second).withValues(alpha: 0.22),
                          second.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // Tilted oversized editorial watermark emblem.
              Positioned(
                right: -10,
                bottom: -14,
                child: IgnorePointer(
                  child: Transform.rotate(
                    angle: -0.22,
                    child: Icon(
                      watermarkIcon,
                      size: 112,
                      color: brightAccent.withValues(alpha: 0.11),
                    ),
                  ),
                ),
              ),
              // Top specular edge sheen.
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  child: Container(
                    height: 2,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withValues(alpha: 0.0),
                          brightAccent.withValues(alpha: 0.90),
                          Colors.white.withValues(alpha: 0.45),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                        stops: const [0.0, 0.25, 0.65, 1.0],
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

  /// Boosts dark or muted accents via HSL so spotlight highlights stay
  /// jewel-toned and crisp over dark editorial surfaces.
  static Color brighten(Color color) {
    final luminance = color.computeLuminance();
    if (luminance > 0.36) return color;
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withSaturation(hsl.saturation < 0.72 ? 0.78 : hsl.saturation)
        .withLightness(0.66)
        .toColor();
  }

  /// Crisp light ink for text rendered inside [FeaturedSpotlightCard].
  static const Color spotlightInk = Color(0xFFF8FAFF);

  /// Muted light ink (80% alpha) for secondary subtitles inside spotlight cards.
  static const Color spotlightMuted = Color(0xCCF8FAFF);
}

/// Frosted status pill built for dark spotlight surfaces.
class SpotlightTagPill extends StatelessWidget {
  const SpotlightTagPill({
    super.key,
    required this.label,
    required this.accent,
    this.icon,
    this.solid = false,
  });

  final String label;
  final Color accent;
  final IconData? icon;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final bright = FeaturedSpotlightCard.brighten(accent);
    final bg = solid ? accent : Colors.white.withValues(alpha: 0.12);
    final fg = solid
        ? (ThemeData.estimateBrightnessForColor(accent) == Brightness.dark
              ? Colors.white
              : const Color(0xFF091126))
        : bright;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.chip),
        border: Border.all(
          color: solid ? accent : bright.withValues(alpha: 0.42),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: AppSpacing.xs),
          ],
          Flexible(
            child: Text(
              label,
              style: AppTextStyles.caption.copyWith(
                color: fg,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.3,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// High-contrast capsule CTA shown in spotlight banners.
class SpotlightCtaPill extends StatelessWidget {
  const SpotlightCtaPill({
    super.key,
    required this.label,
    required this.accent,
    this.icon = Icons.arrow_forward_rounded,
  });

  final String label;
  final Color accent;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final bright = FeaturedSpotlightCard.brighten(accent);
    final isLightBright =
        ThemeData.estimateBrightnessForColor(bright) == Brightness.light;
    final fg = isLightBright ? const Color(0xFF091126) : Colors.white;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bright,
        borderRadius: BorderRadius.circular(AppRadius.chip),
        boxShadow: [
          BoxShadow(
            color: bright.withValues(alpha: 0.35),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: fg,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 4),
          Icon(icon, size: 14, color: fg),
        ],
      ),
    );
  }
}

/// Animated circular progress ring with glowing rounded cap.
class MetricRing extends StatelessWidget {
  const MetricRing({
    super.key,
    required this.progress,
    required this.color,
    required this.centerLabel,
    this.subLabel,
    this.size = 64,
    this.strokeWidth = 6,
    this.trackColor,
    this.labelColor,
  });

  final double progress;
  final Color color;
  final String centerLabel;
  final String? subLabel;
  final double size;
  final double strokeWidth;
  final Color? trackColor;
  final Color? labelColor;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final clamped = progress.clamp(0.0, 1.0);
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final fg = labelColor ?? p.textHigh;
    final track = trackColor ?? Colors.white.withValues(alpha: 0.14);

    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: clamped),
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
        builder: (context, animatedProgress, child) {
          return RepaintBoundary(
            child: CustomPaint(
              painter: _MetricRingPainter(
                progress: animatedProgress,
                color: color,
                trackColor: track,
                strokeWidth: strokeWidth,
              ),
              child: child,
            ),
          );
        },
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                centerLabel,
                style: AppTextStyles.subtitle.copyWith(
                  color: fg,
                  fontSize: size >= 62 ? 16 : 13,
                  fontWeight: FontWeight.w800,
                  height: 1.05,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (subLabel != null)
                Text(
                  subLabel!,
                  style: AppTextStyles.caption.copyWith(
                    color: fg.withValues(alpha: 0.72),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    height: 1.05,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricRingPainter extends CustomPainter {
  const _MetricRingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color color;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - strokeWidth) / 2;
    const startAngle = -1.57079632679; // -pi / 2

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;
    final sweep = 6.28318530718 * progress;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final glowPaint = Paint()
      ..color = color.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth + 3
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, startAngle, sweep, false, glowPaint);

    final arcPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, startAngle, sweep, false, arcPaint);
  }

  @override
  bool shouldRepaint(_MetricRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
