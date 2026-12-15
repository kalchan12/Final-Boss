import 'dart:typed_data';

import 'package:final_boss/core/config/env.dart';
import 'package:final_boss/core/router/app_router.dart';
import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/core/utils/result.dart';
import 'package:final_boss/features/auth/domain/user_profile.dart';
import 'package:final_boss/features/auth/presentation/auth_providers.dart';
import 'package:final_boss/features/auth/presentation/auth_widgets.dart';
import 'package:final_boss/features/submissions/presentation/submissions_providers.dart';
import 'package:final_boss/shared/widgets/big_button.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/responsive_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

/// Two-step multi-role registration screen (Student, Mentor, Parent).
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _step1FormKey = GlobalKey<FormState>();
  final _step2FormKey = GlobalKey<FormState>();
  final _displayNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nicknameController = TextEditingController();
  final _mentorCodeController = TextEditingController();
  final _studentNicknameController = TextEditingController();

  int _step = 0;
  AppRole _role = AppRole.student;
  bool _obscurePassword = true;
  bool _obscureMentorCode = true;
  String? _selectedMentorId;
  Uint8List? _avatarBytes;
  String? _photoError;
  bool _pickingPhoto = false;

  @override
  void dispose() {
    _displayNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _nicknameController.dispose();
    _mentorCodeController.dispose();
    _studentNicknameController.dispose();
    super.dispose();
  }

  void _nextStep() {
    final form = _step1FormKey.currentState;
    if (form == null || !form.validate()) return;
    FocusScope.of(context).unfocus();
    ref.read(authControllerProvider.notifier).clearMessages();
    setState(() {
      _photoError = null;
      _step = 1;
    });
  }

  void _previousStep() {
    FocusScope.of(context).unfocus();
    ref.read(authControllerProvider.notifier).clearMessages();
    setState(() {
      _photoError = null;
      _step = 0;
    });
  }

  Future<void> _pickPhoto(ImageSource source) async {
    setState(() {
      _pickingPhoto = true;
      _photoError = null;
    });
    final result = await ref
        .read(imageProcessorProvider)
        .pickAndCompress(source);
    if (!mounted) return;
    setState(() {
      _pickingPhoto = false;
      switch (result) {
        case Success(:final data):
          if (data != null) {
            _avatarBytes = data.bytes;
          }
        case Failure(:final message):
          _photoError = message;
      }
    });
  }

  Future<void> _submit(List<MentorOption> mentors) async {
    final form = _step2FormKey.currentState;
    if (form == null || !form.validate()) return;

    FocusScope.of(context).unfocus();
    final mentorId = _role == AppRole.student
        ? (_selectedMentorId ?? (mentors.isNotEmpty ? mentors.first.id : null))
        : null;

    await ref
        .read(authControllerProvider.notifier)
        .registerUser(
          role: _role,
          email: _emailController.text.trim(),
          password: _passwordController.text,
          displayName: _displayNameController.text.trim(),
          nickname: _nicknameController.text.trim(),
          mentorId: mentorId,
          mentorCode: _role == AppRole.mentor
              ? _mentorCodeController.text.trim()
              : null,
          studentNickname: _role == AppRole.parent
              ? _studentNicknameController.text.trim()
              : null,
          avatarBytes: _avatarBytes,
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
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                AppStrings.registerTitle,
                                style: AppTextStyles.title.copyWith(
                                  color: p.textHigh,
                                ),
                              ),
                            ),
                            Text(
                              '${_step + 1}/2',
                              style: AppTextStyles.caption.copyWith(
                                color: p.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          _step == 0
                              ? AppStrings.registerStep1Label
                              : AppStrings.registerStep2Label,
                          style: AppTextStyles.caption.copyWith(
                            color: p.textMid,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        _StepProgressBar(step: _step),
                        AuthStatusBanner(
                          errorMessage: authState.errorMessage ?? _photoError,
                          infoMessage: authState.infoMessage,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        if (_step == 0)
                          _buildPage1(p, authState)
                        else
                          _buildPage2(
                            p,
                            authState,
                            mentors,
                            effectiveMentorId,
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
                        style: AppTextStyles.caption.copyWith(color: p.textMid),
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
    );
  }

  Widget _buildPage1(AppPalette p, AuthSessionState authState) {
    return Form(
      key: _step1FormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<AppRole>(
            initialValue: _role,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: AppStrings.roleLabel,
              prefixIcon: Icon(
                switch (_role) {
                  AppRole.student => Icons.school_rounded,
                  AppRole.mentor => Icons.dashboard_rounded,
                  AppRole.parent => Icons.family_restroom_rounded,
                },
                color: p.textMid,
              ),
            ),
            items: const [
              DropdownMenuItem<AppRole>(
                value: AppRole.student,
                child: Text(AppStrings.roleStudent),
              ),
              DropdownMenuItem<AppRole>(
                value: AppRole.mentor,
                child: Text(AppStrings.roleMentor),
              ),
              DropdownMenuItem<AppRole>(
                value: AppRole.parent,
                child: Text(AppStrings.roleParent),
              ),
            ],
            onChanged: authState.isSubmitting
                ? null
                : (selected) {
                    if (selected != null) {
                      setState(() => _role = selected);
                    }
                  },
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: _displayNameController,
            enabled: !authState.isSubmitting,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.words,
            autofillHints: const [AutofillHints.name],
            decoration: InputDecoration(
              labelText: AppStrings.displayNameLabel,
              hintText: AppStrings.displayNameHint,
              prefixIcon: Icon(Icons.person_outline_rounded, color: p.textMid),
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
            controller: _emailController,
            enabled: !authState.isSubmitting,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(
              labelText: AppStrings.emailLabel,
              hintText: AppStrings.emailHint,
              prefixIcon: Icon(Icons.mail_outline_rounded, color: p.textMid),
            ),
            validator: (value) {
              final trimmed = value?.trim() ?? '';
              if (trimmed.isEmpty) {
                return AppStrings.emailRequiredError;
              }
              if (!trimmed.contains('@') || !trimmed.contains('.')) {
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
            onFieldSubmitted: (_) => _nextStep(),
            decoration: InputDecoration(
              labelText: AppStrings.passwordLabel,
              hintText: AppStrings.passwordHint,
              prefixIcon: Icon(Icons.lock_outline_rounded, color: p.textMid),
              suffixIcon: IconButton(
                tooltip: _obscurePassword
                    ? AppStrings.showPasswordTooltip
                    : AppStrings.hidePasswordTooltip,
                onPressed: () {
                  setState(() => _obscurePassword = !_obscurePassword);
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
            label: AppStrings.continueButton,
            icon: Icons.arrow_forward_rounded,
            onPressed: authState.isSubmitting ? null : _nextStep,
          ),
        ],
      ),
    );
  }

  Widget _buildPage2(
    AppPalette p,
    AuthSessionState authState,
    List<MentorOption> mentors,
    String? effectiveMentorId,
  ) {
    return Form(
      key: _step2FormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _OptionalPhotoPicker(
            avatarBytes: _avatarBytes,
            isLoading: _pickingPhoto || authState.isSubmitting,
            onPickGallery: () => _pickPhoto(ImageSource.gallery),
            onPickCamera: () => _pickPhoto(ImageSource.camera),
            onRemove: _avatarBytes == null
                ? null
                : () => setState(() => _avatarBytes = null),
          ),
          const SizedBox(height: AppSpacing.lg),
          TextFormField(
            controller: _nicknameController,
            enabled: !authState.isSubmitting,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: AppStrings.nicknameLabel,
              hintText: AppStrings.nicknameHint,
              prefixIcon: Icon(Icons.alternate_email_rounded, color: p.textMid),
            ),
            validator: (value) {
              final trimmed = value?.trim() ?? '';
              if (trimmed.length < 2 || trimmed.length > 24) {
                return AppStrings.nicknameError;
              }
              return null;
            },
          ),
          if (_role == AppRole.student) ...[
            if (mentors.length > 1) ...[
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                initialValue: effectiveMentorId,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: AppStrings.mentorSelectLabel,
                  prefixIcon: Icon(Icons.school_outlined, color: p.textMid),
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
                    : (value) => setState(() => _selectedMentorId = value),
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
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: p.border),
                ),
                child: Row(
                  children: [
                    Icon(Icons.school_outlined, size: 18, color: p.primary),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        '${AppStrings.mentorLinkedPrefix}${mentors.first.displayName} (@${mentors.first.nickname})',
                        style: AppTextStyles.caption.copyWith(color: p.textMid),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ] else if (_role == AppRole.mentor) ...[
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _mentorCodeController,
              enabled: !authState.isSubmitting,
              obscureText: _obscureMentorCode,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(mentors),
              decoration: InputDecoration(
                labelText: AppStrings.mentorCodeLabel,
                hintText: AppStrings.mentorCodeHint,
                helperText: Env.isConfigured
                    ? null
                    : AppStrings.mentorCodeDemoHint,
                prefixIcon: Icon(Icons.verified_user_outlined, color: p.textMid),
                suffixIcon: IconButton(
                  tooltip: _obscureMentorCode
                      ? AppStrings.showPasswordTooltip
                      : AppStrings.hidePasswordTooltip,
                  onPressed: () {
                    setState(() => _obscureMentorCode = !_obscureMentorCode);
                  },
                  icon: Icon(
                    _obscureMentorCode
                        ? Icons.visibility_rounded
                        : Icons.visibility_off_rounded,
                    color: p.textMid,
                  ),
                ),
              ),
              validator: (value) {
                if ((value?.trim() ?? '').isEmpty) {
                  return AppStrings.mentorCodeRequiredError;
                }
                return null;
              },
            ),
          ] else if (_role == AppRole.parent) ...[
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _studentNicknameController,
              enabled: !authState.isSubmitting,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(mentors),
              decoration: InputDecoration(
                labelText: AppStrings.studentNicknameLinkLabel,
                hintText: AppStrings.studentNicknameLinkHint,
                prefixIcon: Icon(Icons.link_rounded, color: p.textMid),
              ),
              validator: (value) {
                if ((value?.trim() ?? '').length < 2) {
                  return AppStrings.studentNicknameLinkError;
                }
                return null;
              },
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: authState.isSubmitting ? null : _previousStep,
                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                label: const Text(AppStrings.previousStepButton),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: BigButton(
                  label: authState.isSubmitting
                      ? AppStrings.creatingAccount
                      : AppStrings.registerButton,
                  onPressed: authState.isSubmitting
                      ? null
                      : () => _submit(mentors),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepProgressBar extends StatelessWidget {
  const _StepProgressBar({required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 4,
            decoration: BoxDecoration(
              color: p.primary,
              borderRadius: BorderRadius.circular(AppRadius.chip),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Container(
            height: 4,
            decoration: BoxDecoration(
              color: step >= 1 ? p.primary : p.border,
              borderRadius: BorderRadius.circular(AppRadius.chip),
            ),
          ),
        ),
      ],
    );
  }
}

class _OptionalPhotoPicker extends StatelessWidget {
  const _OptionalPhotoPicker({
    required this.avatarBytes,
    required this.isLoading,
    required this.onPickGallery,
    required this.onPickCamera,
    required this.onRemove,
  });

  final Uint8List? avatarBytes;
  final bool isLoading;
  final VoidCallback onPickGallery;
  final VoidCallback onPickCamera;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: p.surfaceHigh,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          ClipOval(
            child: Container(
              width: 56,
              height: 56,
              color: p.surface,
              child: avatarBytes != null
                  ? Image.memory(
                      avatarBytes!,
                      width: 56,
                      height: 56,
                      fit: BoxFit.cover,
                    )
                  : Icon(Icons.person_rounded, size: 28, color: p.textMid),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.optionalPhotoTitle,
                  style: AppTextStyles.body.copyWith(
                    fontWeight: FontWeight.w700,
                    color: p.textHigh,
                  ),
                ),
                Text(
                  AppStrings.optionalPhotoSubtitle,
                  style: AppTextStyles.caption.copyWith(color: p.textMid),
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    TextButton.icon(
                      onPressed: isLoading ? null : onPickGallery,
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: Text(
                        avatarBytes == null
                            ? AppStrings.addPhotoButton
                            : AppStrings.changePhotoButton,
                      ),
                    ),
                    IconButton(
                      tooltip: AppStrings.takePhotoTooltip,
                      onPressed: isLoading ? null : onPickCamera,
                      icon: const Icon(Icons.photo_camera_outlined, size: 20),
                    ),
                    if (onRemove != null)
                      IconButton(
                        tooltip: AppStrings.removePhotoButton,
                        onPressed: isLoading ? null : onRemove,
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          size: 20,
                          color: p.danger,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
