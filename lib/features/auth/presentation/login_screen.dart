import 'package:final_boss/core/config/env.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/shared/widgets/app_icon_badge.dart';
import 'package:final_boss/shared/widgets/big_button.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/responsive_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Email + password login screen. Public sign-ups are disabled by design.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    FocusScope.of(context).unfocus();
    await ref
        .read(authControllerProvider.notifier)
        .signIn(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
  }

  Future<void> _enterDemo(String email) async {
    await ref
        .read(authControllerProvider.notifier)
        .signIn(email: email, password: 'demopassword');
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final authState = ref.watch(authControllerProvider);
    final envConfigured = Env.isConfigured;
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.xl,
            ),
            child: ResponsiveCenter(
              maxWidth: AppBreakpoints.formMaxWidth,
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: AppIconBadge(
                        icon: Icons.shield_rounded,
                        color: p.primary,
                        size: 56,
                        iconSize: 28,
                        filled: true,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      AppStrings.appName,
                      style: AppTextStyles.display.copyWith(color: p.textHigh),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      AppStrings.appTagline,
                      style: AppTextStyles.caption.copyWith(color: p.textMid),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    GameCard(
                      accentPlacement: GameCardAccent.none,
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            AppStrings.loginTitle,
                            style: AppTextStyles.title.copyWith(
                              color: p.textHigh,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            AppStrings.loginSubtitle,
                            style: AppTextStyles.caption.copyWith(
                              color: p.textMid,
                            ),
                          ),
                          AnimatedSize(
                            duration: reduceMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 200),
                            curve: Curves.easeOut,
                            child: authState.errorMessage == null
                                ? const SizedBox.shrink()
                                : Padding(
                                    padding: const EdgeInsets.only(
                                      top: AppSpacing.md,
                                    ),
                                    child: _InlineErrorBanner(
                                      message: authState.errorMessage!,
                                    ),
                                  ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          TextFormField(
                            controller: _emailController,
                            enabled: !authState.isSubmitting,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.email],
                            decoration: InputDecoration(
                              labelText: AppStrings.emailLabel,
                              hintText: AppStrings.emailHint,
                              prefixIcon: Icon(
                                Icons.mail_outline_rounded,
                                color: p.textMid,
                              ),
                            ),
                            validator: (value) {
                              final trimmed = value?.trim() ?? '';
                              if (trimmed.isEmpty) {
                                return AppStrings.emailRequiredError;
                              }
                              if (!trimmed.contains('@') ||
                                  !trimmed.contains('.')) {
                                return AppStrings.emailInvalidError;
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            controller: _passwordController,
                            enabled: !authState.isSubmitting,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.password],
                            onFieldSubmitted: (_) => _submit(),
                            decoration: InputDecoration(
                              labelText: AppStrings.passwordLabel,
                              hintText: AppStrings.passwordHint,
                              prefixIcon: Icon(
                                Icons.lock_outline_rounded,
                                color: p.textMid,
                              ),
                              suffixIcon: IconButton(
                                tooltip: _obscurePassword
                                    ? AppStrings.showPasswordTooltip
                                    : AppStrings.hidePasswordTooltip,
                                onPressed: () {
                                  setState(() {
                                    _obscurePassword = !_obscurePassword;
                                  });
                                },
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_rounded
                                      : Icons.visibility_off_rounded,
                                  color: p.textMid,
                                ),
                              ),
                            ),
                            validator: (value) {
                              final text = value ?? '';
                              if (text.isEmpty) {
                                return AppStrings.passwordRequiredError;
                              }
                              if (text.length < 8) {
                                return AppStrings.passwordTooShortError;
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          BigButton(
                            label: authState.isSubmitting
                                ? AppStrings.loggingIn
                                : AppStrings.loginButton,
                            onPressed: authState.isSubmitting ? null : _submit,
                          ),
                        ],
                      ),
                    ),
                    if (!envConfigured) ...[
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        children: [
                          Expanded(child: Divider(color: p.border, height: 1)),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                            ),
                            child: Text(
                              AppStrings.demoModeLabel,
                              style: AppTextStyles.caption.copyWith(
                                color: p.textMid,
                              ),
                            ),
                          ),
                          Expanded(child: Divider(color: p.border, height: 1)),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          OutlinedButton.icon(
                            onPressed: authState.isSubmitting
                                ? null
                                : () => _enterDemo('student@finalboss.demo'),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: p.surface,
                              textStyle: AppTextStyles.caption.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            icon: const Icon(Icons.school_rounded, size: 18),
                            label: const Text(AppStrings.demoStudentButton),
                          ),
                          OutlinedButton.icon(
                            onPressed: authState.isSubmitting
                                ? null
                                : () => _enterDemo('mentor@finalboss.demo'),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: p.surface,
                              textStyle: AppTextStyles.caption.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            icon: const Icon(Icons.dashboard_rounded, size: 18),
                            label: const Text(AppStrings.demoMentorButton),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InlineErrorBanner extends StatelessWidget {
  const _InlineErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: p.danger.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: p.danger.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline_rounded, size: 18, color: p.danger),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                message,
                style: AppTextStyles.caption.copyWith(color: p.danger),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
