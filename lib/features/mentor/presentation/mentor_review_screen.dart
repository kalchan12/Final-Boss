import 'package:final_boss/core/strings.dart';
import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:final_boss/shared/widgets/empty_state.dart';
import 'package:flutter/material.dart';

/// Phase 0 placeholder for the mentor Review queue tab.
class MentorReviewScreen extends StatelessWidget {
  const MentorReviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppStrings.mentorReviewTitle)),
      body: const Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Center(
          child: EmptyState(
            icon: Icons.fact_check_rounded,
            title: AppStrings.mentorReviewTitle,
            subtitle: AppStrings.mentorReviewSubtitle,
            accentColor: AppColors.flame,
          ),
        ),
      ),
    );
  }
}
