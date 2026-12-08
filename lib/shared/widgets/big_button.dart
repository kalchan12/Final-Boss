import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/core/utils/app_feedback.dart';
import 'package:flutter/material.dart';

/// Full-width primary action button with press-down animation, haptic, and optional sound.
class BigButton extends StatefulWidget {
  const BigButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  State<BigButton> createState() => _BigButtonState();
}

class _BigButtonState extends State<BigButton> {
  bool _pressed = false;

  void _handlePress() {
    AppFeedback.tap(soundEnabled: AppFeedback.readSoundEnabled(context));
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    final buttonChild = widget.icon != null
        ? ElevatedButton.icon(
            onPressed: enabled ? _handlePress : null,
            icon: Icon(widget.icon),
            label: Text(widget.label),
          )
        : ElevatedButton(
            onPressed: enabled ? _handlePress : null,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.button),
              ),
            ),
            child: Text(widget.label),
          );

    return Listener(
      onPointerDown: enabled
          ? (_) => setState(() => _pressed = true)
          : null,
      onPointerUp: (_) => setState(() => _pressed = false),
      onPointerCancel: (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: (_pressed && !reduceMotion) ? 0.97 : 1.0,
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: SizedBox(width: double.infinity, child: buttonChild),
      ),
    );
  }
}
