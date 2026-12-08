import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/shared/widgets/empty_state.dart';
import 'package:flutter/material.dart';

/// Phase 0 placeholder for the student Arena tab.
class ArenaScreen extends StatelessWidget {
  const ArenaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.arenaTitle)),
      body: const Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Center(
          child: EmptyState(
            icon: Icons.emoji_events_rounded,
            title: AppStrings.arenaTitle,
            subtitle: AppStrings.arenaSubtitle,
            accentColor: AppColors.xpGold,
          ),
        ),
      ),
    );
  }
}
