import 'package:final_boss/core/config/env.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/auth/domain/app_role.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/shared/widgets/big_button.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Phase 0 login placeholder with stubbed role preview actions.
class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final envConfigured = Env.isConfigured;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.shield_rounded,
                  size: 64,
                  color: AppColors.primary,
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  AppStrings.appName,
                  style: AppTextStyles.display,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  AppStrings.appTagline,
                  style: AppTextStyles.subtitle.copyWith(
                    color: AppColors.xpGold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xl),
                GameCard(
                  accentColor: envConfigured
                      ? AppColors.success
                      : AppColors.info,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        AppStrings.loginTitle,
                        style: AppTextStyles.title,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      const Text(
                        AppStrings.loginSubtitle,
                        style: AppTextStyles.caption,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Icon(
                            envConfigured
                                ? Icons.check_circle_rounded
                                : Icons.info_outline_rounded,
                            size: 18,
                            color: envConfigured
                                ? AppColors.success
                                : AppColors.info,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              envConfigured
                                  ? AppStrings.supabaseReady
                                  : AppStrings.supabaseMissing,
                              style: AppTextStyles.caption.copyWith(
                                color: envConfigured
                                    ? AppColors.success
                                    : AppColors.info,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                BigButton(
                  label: AppStrings.previewStudent,
                  icon: Icons.school_rounded,
                  onPressed: () {
                    ref.read(stubRoleProvider.notifier).setRole(AppRole.student);
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton.icon(
                  onPressed: () {
                    ref.read(stubRoleProvider.notifier).setRole(AppRole.mentor);
                  },
                  icon: const Icon(Icons.supervisor_account_rounded),
                  label: const Text(AppStrings.previewMentor),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
