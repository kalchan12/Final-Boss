import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_text_styles.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';

/// Displays the current streak count with a pulse when active/extended and freeze chips.
class StreakFlame extends StatefulWidget {
  const StreakFlame({
    super.key,
    required this.streakDays,
    this.freezes = 0,
  });

  final int streakDays;
  final int freezes;

  @override
  State<StreakFlame> createState() => _StreakFlameState();
}

class _StreakFlameState extends State<StreakFlame>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  bool _playedInitial = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _scale = Tween<double>(begin: 1.0, end: 1.18).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_playedInitial) return;
    _playedInitial = true;
    _pulseIfEnabled();
  }

  @override
  void didUpdateWidget(StreakFlame oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.streakDays > oldWidget.streakDays) {
      _pulseIfEnabled();
    }
  }

  void _pulseIfEnabled() {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (widget.streakDays > 0 && !reduceMotion) {
      _controller.forward(from: 0).then((_) {
        if (mounted) _controller.reverse();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isActive = widget.streakDays > 0;
    final flameColor = isActive ? AppColors.flame : AppColors.textMid;
    final clampedFreezes = widget.freezes.clamp(0, 2);

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: AppColors.surfaceHigh,
            borderRadius: BorderRadius.circular(AppRadius.chip),
            border: Border.all(
              color: flameColor.withValues(alpha: isActive ? 0.5 : 0.2),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ScaleTransition(
                scale: _scale,
                child: Icon(
                  Icons.local_fire_department_rounded,
                  color: flameColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                '${widget.streakDays}',
                style: AppTextStyles.statNumber.copyWith(color: flameColor),
              ),
              const SizedBox(width: AppSpacing.xs),
              const Text(
                AppStrings.streakDaysLabel,
                style: AppTextStyles.caption,
              ),
            ],
          ),
        ),
        if (clampedFreezes > 0)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: AppColors.info.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(AppRadius.chip),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < clampedFreezes; i++)
                  const Icon(
                    Icons.ac_unit_rounded,
                    size: 14,
                    color: AppColors.info,
                  ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  '$clampedFreezes ${AppStrings.freezesLabel}',
                  style: AppTextStyles.caption.copyWith(color: AppColors.info),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
