import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';

/// Material 3 theme builder supporting Navy Dark, Clean Light, and Pinkish presets.
class AppTheme {
  const AppTheme._();

  static ThemeData get darkTheme => forPreset(AppThemePreset.navyDark);
  static ThemeData get lightTheme => forPreset(AppThemePreset.light);
  static ThemeData get pinkishTheme => forPreset(AppThemePreset.pinkish);

  static ThemeData forPreset(AppThemePreset preset) {
    final palette = AppPalette.ofPreset(preset);
    final isDark = palette.brightness == Brightness.dark;

    final colorScheme =
        (isDark ? const ColorScheme.dark() : const ColorScheme.light())
            .copyWith(
              primary: palette.primary,
              onPrimary: palette.onPrimary,
              secondary: palette.xpGold,
              onSecondary: palette.onXpGold,
              surface: palette.surface,
              onSurface: palette.textHigh,
              onSurfaceVariant: palette.textMid,
              outline: palette.border,
              outlineVariant: palette.border,
              error: palette.danger,
              onError: palette.onPrimary,
              surfaceContainerHighest: palette.surfaceHigh,
            );

    final textTheme = TextTheme(
      displaySmall: AppTextStyles.display.copyWith(color: palette.textHigh),
      headlineSmall: AppTextStyles.title.copyWith(color: palette.textHigh),
      titleMedium: AppTextStyles.subtitle.copyWith(color: palette.textHigh),
      bodyLarge: AppTextStyles.body.copyWith(color: palette.textHigh),
      bodyMedium: AppTextStyles.body.copyWith(color: palette.textHigh),
      bodySmall: AppTextStyles.caption.copyWith(color: palette.textMid),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: palette.brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.bg,
      fontFamily: AppTextStyles.fontFamily,
      textTheme: textTheme,
      extensions: [palette],
      appBarTheme: AppBarTheme(
        backgroundColor: palette.bg,
        foregroundColor: palette.textHigh,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: AppTextStyles.title.copyWith(color: palette.textHigh),
      ),
      cardTheme: CardThemeData(
        color: palette.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: palette.border, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      dividerTheme: DividerThemeData(color: palette.border, thickness: 1),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: palette.primary,
          foregroundColor: palette.onPrimary,
          minimumSize: const Size.fromHeight(48),
          elevation: 0,
          textStyle: AppTextStyles.subtitle.copyWith(color: palette.onPrimary),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: palette.primary,
          foregroundColor: palette.onPrimary,
          minimumSize: const Size(48, 48),
          textStyle: AppTextStyles.body.copyWith(
            fontWeight: FontWeight.w700,
            color: palette.onPrimary,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.textHigh,
          minimumSize: const Size(48, 48),
          side: BorderSide(color: palette.border, width: 1.5),
          textStyle: AppTextStyles.subtitle.copyWith(color: palette.textHigh),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.primary,
          minimumSize: const Size(48, 48),
          textStyle: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: palette.surfaceHigh,
        selectedColor: palette.primary.withValues(alpha: 0.18),
        labelStyle: AppTextStyles.caption.copyWith(color: palette.textHigh),
        side: BorderSide(color: palette.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.chip),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: palette.surface,
          foregroundColor: palette.textHigh,
          selectedBackgroundColor: palette.primary.withValues(alpha: 0.18),
          selectedForegroundColor: palette.primary,
          side: BorderSide(color: palette.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surface,
        titleTextStyle: AppTextStyles.title.copyWith(color: palette.textHigh),
        contentTextStyle: AppTextStyles.body.copyWith(color: palette.textHigh),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(color: palette.border),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surface,
        modalBackgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: palette.border,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.card),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.textHigh,
        contentTextStyle: AppTextStyles.body.copyWith(color: palette.bg),
        behavior: SnackBarBehavior.fixed,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surfaceHigh,
        labelStyle: AppTextStyles.caption.copyWith(color: palette.textMid),
        hintStyle: AppTextStyles.caption.copyWith(
          color: palette.textMid.withValues(alpha: 0.75),
        ),
        errorStyle: AppTextStyles.caption.copyWith(color: palette.danger),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
          borderSide: BorderSide(color: palette.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
          borderSide: BorderSide(color: palette.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
          borderSide: BorderSide(color: palette.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
          borderSide: BorderSide(color: palette.danger, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.button),
          borderSide: BorderSide(color: palette.danger, width: 1.5),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: palette.primary.withValues(alpha: 0.16),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return AppTextStyles.caption.copyWith(
            color: isSelected ? palette.textHigh : palette.textMid,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: isSelected ? palette.primary : palette.textMid,
          );
        }),
      ),
    );
  }
}
