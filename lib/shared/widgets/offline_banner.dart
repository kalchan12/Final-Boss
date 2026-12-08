import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';

/// Non-blocking banner shown when displaying cached data while offline.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: p.flame.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.button),
        border: Border.all(color: p.flame.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(Icons.wifi_off_rounded, size: 18, color: p.flame),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              AppStrings.offlineBannerText,
              style: AppTextStyles.caption.copyWith(color: p.textHigh),
            ),
          ),
        ],
      ),
    );
  }
}
