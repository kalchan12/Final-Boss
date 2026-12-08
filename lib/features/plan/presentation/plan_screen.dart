import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/shared/widgets/empty_state.dart';
import 'package:flutter/material.dart';

/// Phase 0 placeholder for the student Plan tab.
class PlanScreen extends StatelessWidget {
  const PlanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.planTitle)),
      body: const Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Center(
          child: EmptyState(
            icon: Icons.calendar_month_rounded,
            title: AppStrings.planTitle,
            subtitle: AppStrings.planSubtitle,
            accentColor: AppColors.info,
          ),
        ),
      ),
    );
  }
}
