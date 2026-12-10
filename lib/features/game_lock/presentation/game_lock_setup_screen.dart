import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/features/game_lock/domain/game_lock_models.dart';
import 'package:final_boss/features/game_lock/presentation/game_lock_providers.dart';
import 'package:final_boss/shared/widgets/big_button.dart';
import 'package:final_boss/shared/widgets/game_card.dart';
import 'package:final_boss/shared/widgets/responsive_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Parent-supervised Study Lock setup screen including PIN, app selection,
/// Device Admin, Battery exemption, and Tecno/Infinix/Itel autostart guide.
class GameLockSetupScreen extends ConsumerStatefulWidget {
  const GameLockSetupScreen({super.key});

  @override
  ConsumerState<GameLockSetupScreen> createState() =>
      _GameLockSetupScreenState();
}

class _GameLockSetupScreenState extends ConsumerState<GameLockSetupScreen> {
  final _pinCtrl = TextEditingController();
  bool _hasPin = false;
  bool _isBusy = false;
  List<InstalledAppInfo> _apps = const [];

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadAll);
  }

  @override
  void dispose() {
    _pinCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    final pinStore = ref.read(parentPinStoreProvider);
    final bridge = ref.read(gameLockBridgeProvider);

    final hasPin = await pinStore.hasPin();
    final apps = await bridge.listInstalledApps();
    await ref.read(gameLockProvider.notifier).refreshNativeStatus();

    if (!mounted) return;
    setState(() {
      _hasPin = hasPin;
      _apps = apps;
    });
  }

  Future<void> _savePin() async {
    final ok = await ref.read(parentPinStoreProvider).setPin(_pinCtrl.text);
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.gameLockPinInvalidError)),
      );
      return;
    }
    _pinCtrl.clear();
    setState(() => _hasPin = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(AppStrings.gameLockPinSavedMessage)),
    );
  }

  Future<void> _toggleEnabled(bool nextEnabled) async {
    if (!nextEnabled) {
      await _promptDisableWithPin();
      return;
    }

    if (!_hasPin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.gameLockPinInvalidError)),
      );
      return;
    }

    await _saveNativeAndSync(enabled: true);
  }

  Future<void> _promptDisableWithPin() async {
    final ctrl = TextEditingController();
    final confirmed = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(AppStrings.gameLockEnterPinToTurnOff),
        content: TextField(
          controller: ctrl,
          obscureText: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: AppStrings.gameLockPinSetHint,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text(AppStrings.cancelButton),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text),
            child: const Text(AppStrings.gameLockConfirmPinButton),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (confirmed == null || !mounted) return;

    setState(() => _isBusy = true);
    final ok = await ref
        .read(gameLockProvider.notifier)
        .disableBlockerWithPin(confirmed);
    if (!mounted) return;
    setState(() => _isBusy = false);

    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.gameLockPinWrongError)),
      );
    }
  }

  Future<void> _toggleAppPackage(String pkg, bool selected) async {
    final current = ref.read(gameLockProvider).status;
    final nextSet = current.blockedPackages.toSet();
    if (selected) {
      nextSet.add(pkg);
    } else {
      nextSet.remove(pkg);
    }
    await _saveNativeAndSync(
      enabled: current.enabled,
      blockedPackages: nextSet.toList()..sort(),
    );
  }

  Future<void> _saveNativeAndSync({
    required bool enabled,
    List<String>? blockedPackages,
  }) async {
    setState(() => _isBusy = true);
    final bridge = ref.read(gameLockBridgeProvider);
    final current = ref.read(gameLockProvider).status;

    await bridge.updateConfig(
      enabled: enabled,
      blockedPackages: blockedPackages ?? current.blockedPackages,
      unlockedUntilMs: current.unlockedUntilMs,
    );
    await ref.read(gameLockProvider.notifier).syncWithRemote();
    await ref.read(gameLockProvider.notifier).refreshNativeStatus();

    if (!mounted) return;
    setState(() => _isBusy = false);
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(gameLockProvider).status;
    final bridge = ref.read(gameLockBridgeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.gameLockSetupTitle)),
      body: ResponsiveCenter(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            GameCard(
              accentColor: AppColors.info,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.shield_rounded, color: AppColors.info),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      AppStrings.gameLockPrivacyNotice,
                      style: AppTextStyles.caption,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            GameCard(
              accentColor: AppColors.primary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    AppStrings.gameLockPinTitle,
                    style: AppTextStyles.subtitle,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    _hasPin
                        ? 'PIN configured'
                        : 'Set a PIN before enabling lock',
                    style: AppTextStyles.caption.copyWith(
                      color: _hasPin ? AppColors.success : AppColors.xpGold,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _pinCtrl,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: AppStrings.gameLockPinSetHint,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  BigButton(
                    label: AppStrings.gameLockPinSaveButton,
                    icon: Icons.pin_rounded,
                    onPressed: _isBusy ? null : _savePin,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            GameCard(
              accentColor: status.enabled ? AppColors.flame : AppColors.textMid,
              child: SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: status.enabled,
                onChanged: _isBusy ? null : _toggleEnabled,
                title: const Text(
                  AppStrings.gameLockEnableSwitchTitle,
                  style: AppTextStyles.subtitle,
                ),
                subtitle: Text(
                  '${status.blockedPackages.length} apps locked',
                  style: AppTextStyles.caption,
                ),
                activeTrackColor: AppColors.flame,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            GameCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    AppStrings.gameLockPermissionsTitle,
                    style: AppTextStyles.subtitle,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      AppStrings.gameLockAccessibilityStep,
                      style: AppTextStyles.body,
                    ),
                    trailing: Icon(
                      status.accessibilityEnabled
                          ? Icons.check_circle_rounded
                          : Icons.open_in_new_rounded,
                      color: status.accessibilityEnabled
                          ? AppColors.success
                          : AppColors.primary,
                    ),
                    onTap: () => bridge.openAccessibilitySettings(),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      AppStrings.gameLockDeviceAdminStep,
                      style: AppTextStyles.body,
                    ),
                    trailing: Icon(
                      status.deviceAdminEnabled
                          ? Icons.check_circle_rounded
                          : Icons.open_in_new_rounded,
                      color: status.deviceAdminEnabled
                          ? AppColors.success
                          : AppColors.primary,
                    ),
                    onTap: () => bridge.requestDeviceAdmin(),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      AppStrings.gameLockBatteryStep,
                      style: AppTextStyles.body,
                    ),
                    trailing: const Icon(
                      Icons.battery_saver_rounded,
                      color: AppColors.primary,
                    ),
                    onTap: () => bridge.openBatteryOptimizationSettings(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            const GameCard(
              accentColor: AppColors.xpGold,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    AppStrings.gameLockTecnoGuideTitle,
                    style: AppTextStyles.subtitle,
                  ),
                  SizedBox(height: AppSpacing.sm),
                  Text(
                    AppStrings.gameLockTecnoGuideBody,
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            GameCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    AppStrings.gameLockSelectAppsTitle,
                    style: AppTextStyles.subtitle,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (_apps.isEmpty)
                    const Text(
                      AppStrings.gameLockNoAppsFound,
                      style: AppTextStyles.caption,
                    )
                  else
                    for (final app in _apps)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: status.blockedPackages.contains(app.packageName),
                        title: Text(app.appName, style: AppTextStyles.body),
                        subtitle: Text(
                          app.packageName,
                          style: AppTextStyles.caption,
                        ),
                        onChanged: _isBusy
                            ? null
                            : (checked) => _toggleAppPackage(
                                app.packageName,
                                checked ?? false,
                              ),
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
