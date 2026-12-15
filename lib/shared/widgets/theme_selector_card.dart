import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/core/theme/theme_provider.dart';
import 'package:final_boss/core/utils/app_feedback.dart';
import 'package:final_boss/shared/widgets/app_icon_badge.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Clean 3-preset theme switcher with compact swatch pills.
class ThemeSelectorCard extends ConsumerWidget {
  const ThemeSelectorCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(themePresetProvider);
    final p = context.palette;

    return GameCard(
      accentPlacement: GameCardAccent.none,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: AppStrings.themePickerTitle,
            icon: Icons.palette_rounded,
            accent: p.primary,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _ThemeSwatchTile(
                  label: AppStrings.themeNavyDarkLabel,
                  preview: AppPalette.navyDark,
                  selected: active == AppThemePreset.navyDark,
                  onTap: () => _select(context, ref, AppThemePreset.navyDark),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _ThemeSwatchTile(
                  label: AppStrings.themeLightLabel,
                  preview: AppPalette.light,
                  selected: active == AppThemePreset.light,
                  onTap: () => _select(context, ref, AppThemePreset.light),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _ThemeSwatchTile(
                  label: AppStrings.themePinkishLabel,
                  preview: AppPalette.pinkish,
                  selected: active == AppThemePreset.pinkish,
                  onTap: () => _select(context, ref, AppThemePreset.pinkish),
                ),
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

class _ThemeSwatchTile extends StatelessWidget {
  const _ThemeSwatchTile({
    required this.label,
    required this.preview,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final AppPalette preview;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: AnimatedContainer(
          duration: MediaQuery.of(context).disableAnimations
              ? Duration.zero
              : const Duration(milliseconds: 180),
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: selected
                ? p.primary.withValues(alpha: 0.12)
                : p.surfaceHigh.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(
              color: selected ? p.primary : p.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [preview.bg, preview.primary],
                    stops: const [0.45, 0.55],
                  ),
                  border: Border.all(
                    color: selected ? p.primary : preview.border,
                    width: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                label,
                style: AppTextStyles.caption.copyWith(
                  color: selected ? p.primary : p.textHigh,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
