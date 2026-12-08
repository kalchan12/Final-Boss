import 'package:flutter/material.dart';

/// Available Gen-Z visual themes per DESIGN.md.
enum AppThemePreset {
  navyDark('navy_dark'),
  light('light'),
  pinkish('pinkish');

  const AppThemePreset(this.storageKey);
  final String storageKey;

  static AppThemePreset fromStorage(String? raw) {
    for (final preset in values) {
      if (preset.storageKey == raw) return preset;
    }
    return AppThemePreset.navyDark;
  }
}

/// Custom Material 3 ThemeExtension carrying active palette tokens.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.brightness,
    required this.bg,
    required this.surface,
    required this.surfaceHigh,
    required this.border,
    required this.primary,
    required this.onPrimary,
    required this.xpGold,
    required this.onXpGold,
    required this.flame,
    required this.success,
    required this.warning,
    required this.danger,
    required this.info,
    required this.textHigh,
    required this.textMid,
  });

  final Brightness brightness;
  final Color bg;
  final Color surface;
  final Color surfaceHigh;
  final Color border;
  final Color primary;
  final Color onPrimary;
  final Color xpGold;
  final Color onXpGold;
  final Color flame;
  final Color success;
  final Color warning;
  final Color danger;
  final Color info;
  final Color textHigh;
  final Color textMid;

  /// Default Gen-Z Navy Dark palette.
  static const AppPalette navyDark = AppPalette(
    brightness: Brightness.dark,
    bg: Color(0xFF070D1F),
    surface: Color(0xFF0F1A36),
    surfaceHigh: Color(0xFF182750),
    border: Color(0xFF263B70),
    primary: Color(0xFF2E58FF),
    onPrimary: Color(0xFFFFFFFF),
    xpGold: Color(0xFFFFD147),
    onXpGold: Color(0xFF091126),
    flame: Color(0xFFFF7A45),
    success: Color(0xFF22D38B),
    warning: Color(0xFFFFB020),
    danger: Color(0xFFFF4D6D),
    info: Color(0xFF38BDF8),
    textHigh: Color(0xFFF4F7FF),
    textMid: Color(0xFFA3B4DC),
  );

  /// Clean Gen-Z Daylight Light palette.
  static const AppPalette light = AppPalette(
    brightness: Brightness.light,
    bg: Color(0xFFF4F7FC),
    surface: Color(0xFFFFFFFF),
    surfaceHigh: Color(0xFFE9EFFA),
    border: Color(0xFFD5DFEF),
    primary: Color(0xFF2455FF),
    onPrimary: Color(0xFFFFFFFF),
    xpGold: Color(0xFF9E5A07),
    onXpGold: Color(0xFFFFFFFF),
    flame: Color(0xFFD9541E),
    success: Color(0xFF118A56),
    warning: Color(0xFFB86E00),
    danger: Color(0xFFD9264B),
    info: Color(0xFF0277BD),
    textHigh: Color(0xFF0F172A),
    textMid: Color(0xFF475569),
  );

  /// Gen-Z Berry/Blush Pinkish palette for the ladies.
  static const AppPalette pinkish = AppPalette(
    brightness: Brightness.light,
    bg: Color(0xFFFFF3F7),
    surface: Color(0xFFFFFFFF),
    surfaceHigh: Color(0xFFFCE4EE),
    border: Color(0xFFF5C7DA),
    primary: Color(0xFFD1175B),
    onPrimary: Color(0xFFFFFFFF),
    xpGold: Color(0xFF9E5A07),
    onXpGold: Color(0xFFFFFFFF),
    flame: Color(0xFFDF4820),
    success: Color(0xFF118A56),
    warning: Color(0xFFB86E00),
    danger: Color(0xFFC91D48),
    info: Color(0xFF0E7490),
    textHigh: Color(0xFF28101C),
    textMid: Color(0xFF6D4257),
  );

  static AppPalette ofPreset(AppThemePreset preset) {
    return switch (preset) {
      AppThemePreset.navyDark => navyDark,
      AppThemePreset.light => light,
      AppThemePreset.pinkish => pinkish,
    };
  }

  @override
  AppPalette copyWith({
    Brightness? brightness,
    Color? bg,
    Color? surface,
    Color? surfaceHigh,
    Color? border,
    Color? primary,
    Color? onPrimary,
    Color? xpGold,
    Color? onXpGold,
    Color? flame,
    Color? success,
    Color? warning,
    Color? danger,
    Color? info,
    Color? textHigh,
    Color? textMid,
  }) {
    return AppPalette(
      brightness: brightness ?? this.brightness,
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      surfaceHigh: surfaceHigh ?? this.surfaceHigh,
      border: border ?? this.border,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      xpGold: xpGold ?? this.xpGold,
      onXpGold: onXpGold ?? this.onXpGold,
      flame: flame ?? this.flame,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      info: info ?? this.info,
      textHigh: textHigh ?? this.textHigh,
      textMid: textMid ?? this.textMid,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      brightness: t < 0.5 ? brightness : other.brightness,
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceHigh: Color.lerp(surfaceHigh, other.surfaceHigh, t)!,
      border: Color.lerp(border, other.border, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      xpGold: Color.lerp(xpGold, other.xpGold, t)!,
      onXpGold: Color.lerp(onXpGold, other.onXpGold, t)!,
      flame: Color.lerp(flame, other.flame, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      info: Color.lerp(info, other.info, t)!,
      textHigh: Color.lerp(textHigh, other.textHigh, t)!,
      textMid: Color.lerp(textMid, other.textMid, t)!,
    );
  }
}

extension AppPaletteContext on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.navyDark;
}

/// Default token constants for non-widget code / subject hex parsing.
/// Widgets should read `context.palette` so Navy Dark, Light, and Pinkish work.
class AppColors {
  const AppColors._();

  static const Color bg = Color(0xFF070D1F);
  static const Color surface = Color(0xFF0F1A36);
  static const Color surfaceHigh = Color(0xFF182750);
  static const Color primary = Color(0xFF4F7CFF);
  static const Color xpGold = Color(0xFFFFD147);
  static const Color flame = Color(0xFFFF7A45);
  static const Color success = Color(0xFF22D38B);
  static const Color danger = Color(0xFFFF4D6D);
  static const Color info = Color(0xFF38BDF8);
  static const Color textHigh = Color(0xFFF4F7FF);
  static const Color textMid = Color(0xFFA3B4DC);

  /// Bright subject accent palette stored as hex in `public.subjects.color`.
  static const List<String> subjectPaletteHex = [
    '#4F7CFF',
    '#38BDF8',
    '#22D38B',
    '#FFD147',
    '#FF7A45',
    '#E11D74',
  ];

  static Color fromSubjectHex(String hex) {
    final cleaned = hex.replaceFirst('#', '').trim();
    if (cleaned.length == 6) {
      final value = int.tryParse('FF$cleaned', radix: 16);
      if (value != null) return Color(value);
    }
    return primary;
  }
}

class AppSpacing {
  const AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

class AppRadius {
  const AppRadius._();

  /// DESIGN.md: 12 for cards, buttons, and fields; 999 for pills and chips.
  static const double card = 12;
  static const double button = 12;
  static const double chip = 999;
}
