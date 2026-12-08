import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/shared/widgets/empty_state.dart';
import 'package:flutter/material.dart';

/// Phase 0 placeholder for the mentor Students tab.
class MentorStudentsScreen extends StatelessWidget {
  const MentorStudentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.mentorStudentsTitle)),
      body: const Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Center(
          child: EmptyState(
            icon: Icons.groups_rounded,
            title: AppStrings.mentorStudentsTitle,
            subtitle: AppStrings.mentorStudentsSubtitle,
            accentColor: AppColors.info,
          ),
        ),
      ),
    );
  }
}
