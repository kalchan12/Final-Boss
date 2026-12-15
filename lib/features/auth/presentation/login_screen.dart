import 'package:final_boss/core/config/env.dart';
import 'package:final_boss/core/router/app_router.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/auth/presentation/auth_widgets.dart';
import 'package:final_boss/shared/widgets/big_button.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/responsive_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Email + password login screen.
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

  void _goToRegister() {
    ref.read(authControllerProvider.notifier).clearMessages();
    GoRouter.maybeOf(context)?.go(AppRoutes.register);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final authState = ref.watch(authControllerProvider);
    final envConfigured = Env.isConfigured;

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
                    const AuthBrandHeader(
                      title: AppStrings.appName,
                      subtitle: AppStrings.appTagline,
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
                          AuthStatusBanner(
                            errorMessage: authState.errorMessage,
                            infoMessage: authState.infoMessage,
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
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          AppStrings.newUserPrompt,
                          style: AppTextStyles.caption.copyWith(
                            color: p.textMid,
                          ),
                        ),
                        TextButton(
                          onPressed: authState.isSubmitting
                              ? null
                              : _goToRegister,
                          child: const Text(AppStrings.registerButton),
                        ),
                      ],
                    ),
                    if (!envConfigured) ...[
                      const SizedBox(height: AppSpacing.md),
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
                          OutlinedButton.icon(
                            onPressed: authState.isSubmitting
                                ? null
                                : () => _enterDemo('parent@finalboss.demo'),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: p.surface,
                              textStyle: AppTextStyles.caption.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            icon: const Icon(
                              Icons.family_restroom_rounded,
                              size: 18,
                            ),
                            label: const Text(AppStrings.demoParentButton),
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
