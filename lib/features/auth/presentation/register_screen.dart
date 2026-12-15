import 'package:final_boss/core/router/app_router.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/auth/domain/user_profile.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/auth/presentation/auth_widgets.dart';
import 'package:final_boss/shared/widgets/big_button.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/responsive_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Student self-registration screen linked to a default or selected mentor.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _displayNameController = TextEditingController();
  final _nicknameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  String? _selectedMentorId;

  @override
  void dispose() {
    _displayNameController.dispose();
    _nicknameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit(List<MentorOption> mentors) async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    FocusScope.of(context).unfocus();
    final mentorId =
        _selectedMentorId ?? (mentors.isNotEmpty ? mentors.first.id : null);

    await ref
        .read(authControllerProvider.notifier)
        .registerStudent(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          displayName: _displayNameController.text.trim(),
          nickname: _nicknameController.text.trim(),
          mentorId: mentorId,
        );
  }

  void _goToLogin() {
    ref.read(authControllerProvider.notifier).clearMessages();
    GoRouter.maybeOf(context)?.go(AppRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final authState = ref.watch(authControllerProvider);
    final mentorsAsync = ref.watch(availableMentorsProvider);
    final mentors = mentorsAsync.asData?.value ?? const <MentorOption>[];
    final effectiveMentorId =
        _selectedMentorId ?? (mentors.isNotEmpty ? mentors.first.id : null);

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
                      subtitle: AppStrings.registerSubtitle,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    GameCard(
                      accentPlacement: GameCardAccent.none,
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            AppStrings.registerTitle,
                            style: AppTextStyles.title.copyWith(
                              color: p.textHigh,
                            ),
                          ),
                          AuthStatusBanner(
                            errorMessage: authState.errorMessage,
                            infoMessage: authState.infoMessage,
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          TextFormField(
                            controller: _displayNameController,
                            enabled: !authState.isSubmitting,
                            textInputAction: TextInputAction.next,
                            textCapitalization: TextCapitalization.words,
                            autofillHints: const [AutofillHints.name],
                            decoration: InputDecoration(
                              labelText: AppStrings.displayNameLabel,
                              hintText: AppStrings.displayNameHint,
                              prefixIcon: Icon(
                                Icons.person_outline_rounded,
                                color: p.textMid,
                              ),
                            ),
                            validator: (value) {
                              final trimmed = value?.trim() ?? '';
                              if (trimmed.length < 2 || trimmed.length > 60) {
                                return AppStrings.displayNameError;
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            controller: _nicknameController,
                            enabled: !authState.isSubmitting,
                            textInputAction: TextInputAction.next,
                            decoration: InputDecoration(
                              labelText: AppStrings.nicknameLabel,
                              hintText: AppStrings.nicknameHint,
                              prefixIcon: Icon(
                                Icons.alternate_email_rounded,
                                color: p.textMid,
                              ),
                            ),
                            validator: (value) {
                              final trimmed = value?.trim() ?? '';
                              if (trimmed.length < 2 || trimmed.length > 24) {
                                return AppStrings.nicknameError;
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: AppSpacing.md),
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
                            autofillHints: const [AutofillHints.newPassword],
                            onFieldSubmitted: (_) => _submit(mentors),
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
                          if (mentors.length > 1) ...[
                            const SizedBox(height: AppSpacing.md),
                            DropdownButtonFormField<String>(
                              initialValue: effectiveMentorId,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: AppStrings.mentorSelectLabel,
                                prefixIcon: Icon(
                                  Icons.school_outlined,
                                  color: p.textMid,
                                ),
                              ),
                              items: [
                                for (final m in mentors)
                                  DropdownMenuItem<String>(
                                    value: m.id,
                                    child: Text(
                                      '${m.displayName} (@${m.nickname})',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              onChanged: authState.isSubmitting
                                  ? null
                                  : (value) =>
                                        setState(() => _selectedMentorId = value),
                            ),
                          ] else if (mentors.length == 1) ...[
                            const SizedBox(height: AppSpacing.md),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                                vertical: AppSpacing.sm,
                              ),
                              decoration: BoxDecoration(
                                color: p.surfaceHigh,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.card,
                                ),
                                border: Border.all(color: p.border),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.school_outlined,
                                    size: 18,
                                    color: p.primary,
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      '${AppStrings.mentorLinkedPrefix}${mentors.first.displayName} (@${mentors.first.nickname})',
                                      style: AppTextStyles.caption.copyWith(
                                        color: p.textMid,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.lg),
                          BigButton(
                            label: authState.isSubmitting
                                ? AppStrings.creatingAccount
                                : AppStrings.registerButton,
                            onPressed: authState.isSubmitting
                                ? null
                                : () => _submit(mentors),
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
                          AppStrings.haveAccountPrompt,
                          style: AppTextStyles.caption.copyWith(
                            color: p.textMid,
                          ),
                        ),
                        TextButton(
                          onPressed: authState.isSubmitting ? null : _goToLogin,
                          child: const Text(AppStrings.loginButton),
                        ),
                      ],
                    ),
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
