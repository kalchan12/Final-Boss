import 'package:flutter/material.dart';

/// Design tokens from DESIGN.md. Never hardcode raw hex values in widgets.
class AppColors {
  const AppColors._();

  static const Color bg = Color(0xFF0F1220);
  static const Color surface = Color(0xFF1A1F36);
  static const Color surfaceHigh = Color(0xFF242A47);
  static const Color primary = Color(0xFF7C5CFF);
  static const Color xpGold = Color(0xFFFFC845);
  static const Color flame = Color(0xFFFF8A3D);
  static const Color success = Color(0xFF2ED573);
  static const Color danger = Color(0xFFFF5C7A);
  static const Color info = Color(0xFF38BDF8);
  static const Color textHigh = Color(0xFFF4F5FB);
  static const Color textMid = Color(0xFFA9AFCB);

  /// Bright subject accent palette stored as hex in `public.subjects.color`.
  static const List<String> subjectPaletteHex = [
    '#7C5CFF',
    '#38BDF8',
    '#2ED573',
    '#FFC845',
    '#FF8A3D',
    '#FF5C7A',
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

  static const double card = 20;
  static const double button = 16;
  static const double chip = 999;
}
