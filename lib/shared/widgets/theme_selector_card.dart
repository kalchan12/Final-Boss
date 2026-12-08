import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/core/theme/theme_provider.dart';
import 'package:final_boss/core/utils/app_feedback.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Shared 3-preset theme switcher (Navy Dark, Clean Light, Pinkish).
class ThemeSelectorCard extends ConsumerWidget {
  const ThemeSelectorCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(themePresetProvider);
    final p = context.palette;

    return GameCard(
      accentColor: p.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(AppStrings.themePickerTitle, style: AppTextStyles.subtitle),
          const SizedBox(height: AppSpacing.xs),
          Text(
            AppStrings.themePickerSubtitle,
            style: AppTextStyles.caption.copyWith(color: p.textMid),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              _ThemeChip(
                label: AppStrings.themeNavyDarkLabel,
                swatch: AppPalette.navyDark.bg,
                accent: AppPalette.navyDark.primary,
                selected: active == AppThemePreset.navyDark,
                onTap: () => _select(context, ref, AppThemePreset.navyDark),
              ),
              _ThemeChip(
                label: AppStrings.themeLightLabel,
                swatch: AppPalette.light.bg,
                accent: AppPalette.light.primary,
                selected: active == AppThemePreset.light,
                onTap: () => _select(context, ref, AppThemePreset.light),
              ),
              _ThemeChip(
                label: AppStrings.themePinkishLabel,
                swatch: AppPalette.pinkish.bg,
                accent: AppPalette.pinkish.primary,
                selected: active == AppThemePreset.pinkish,
                onTap: () => _select(context, ref, AppThemePreset.pinkish),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _select(BuildContext context, WidgetRef ref, AppThemePreset preset) {
    AppFeedback.tap(soundEnabled: AppFeedback.readSoundEnabled(context));
    ref.read(themePresetProvider.notifier).select(preset);
  }
}

class _ThemeChip extends StatelessWidget {
  const _ThemeChip({
    required this.label,
    required this.swatch,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color swatch;
  final Color accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ChoiceChip(
      selected: selected,
      onSelected: (_) => onTap(),
      avatar: CircleAvatar(
        backgroundColor: swatch,
        child: Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
        ),
      ),
      label: Text(label),
      selectedColor: p.primary.withValues(alpha: 0.16),
      side: BorderSide(
        color: selected ? p.primary : p.border,
        width: selected ? 1.5 : 1,
      ),
    );
  }
}
