import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/shared/widgets/app_icon_badge.dart';
import 'package:flutter/material.dart';

/// Shared compact brand header for Login and Register screens.
class AuthBrandHeader extends StatelessWidget {
  const AuthBrandHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.icon = Icons.shield_rounded,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: AppIconBadge(
            icon: icon,
            color: p.primary,
            size: 56,
            iconSize: 28,
            filled: true,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          title,
          style: AppTextStyles.display.copyWith(color: p.textHigh),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          subtitle,
          style: AppTextStyles.caption.copyWith(color: p.textMid),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

/// Animated inline status banner used inside auth cards for errors or notices.
class AuthStatusBanner extends StatelessWidget {
  const AuthStatusBanner({
    super.key,
    required this.errorMessage,
    this.infoMessage,
  });

  final String? errorMessage;
  final String? infoMessage;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final p = context.palette;
    final message = errorMessage ?? infoMessage;
    final isError = errorMessage != null;
    final tone = isError ? p.danger : p.info;
    final icon = isError
        ? Icons.error_outline_rounded
        : Icons.mark_email_read_outlined;

    return AnimatedSize(
      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      child: message == null
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Semantics(
                liveRegion: true,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: tone.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(color: tone.withValues(alpha: 0.35)),
                  ),
                  child: Row(
                    children: [
                      Icon(icon, size: 18, color: tone),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          message,
                          style: AppTextStyles.caption.copyWith(color: tone),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
