import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/core/theme/theme_provider.dart';
import 'package:final_boss/core/utils/app_feedback.dart';
import 'package:final_boss/shared/widgets/app_icon_badge.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Shared 3-preset theme switcher with miniature live palette previews.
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
          const SizedBox(height: AppSpacing.xs),
          Text(
            AppStrings.themePickerSubtitle,
            style: AppTextStyles.caption.copyWith(color: p.textMid),
          ),
          const SizedBox(height: AppSpacing.md),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _ThemePreviewTile(
                    label: AppStrings.themeNavyDarkLabel,
                    preview: AppPalette.navyDark,
                    selected: active == AppThemePreset.navyDark,
                    onTap: () => _select(context, ref, AppThemePreset.navyDark),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _ThemePreviewTile(
                    label: AppStrings.themeLightLabel,
                    preview: AppPalette.light,
                    selected: active == AppThemePreset.light,
                    onTap: () => _select(context, ref, AppThemePreset.light),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _ThemePreviewTile(
                    label: AppStrings.themePinkishLabel,
                    preview: AppPalette.pinkish,
                    selected: active == AppThemePreset.pinkish,
                    onTap: () => _select(context, ref, AppThemePreset.pinkish),
                  ),
                ),
              ],
            ),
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

class _ThemePreviewTile extends StatelessWidget {
  const _ThemePreviewTile({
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
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: selected
                ? p.primary.withValues(alpha: 0.12)
                : p.surfaceHigh.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(
              color: selected ? p.primary : p.border,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 44,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: preview.bg,
                  borderRadius: BorderRadius.circular(AppRadius.button - 4),
                  border: Border.all(color: preview.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 18,
                          height: 5,
                          decoration: BoxDecoration(
                            color: preview.primary,
                            borderRadius: BorderRadius.circular(AppRadius.chip),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: preview.xpGold,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      height: 14,
                      decoration: BoxDecoration(
                        color: preview.surface,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: preview.border, width: 0.75),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (selected) ...[
                    Icon(
                      Icons.check_circle_rounded,
                      size: 14,
                      color: p.primary,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      style: AppTextStyles.caption.copyWith(
                        color: selected ? p.primary : p.textHigh,
                        fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
