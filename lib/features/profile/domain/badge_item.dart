import 'package:flutter/material.dart';

/// Immutable achievement badge paired with student unlock state.
class BadgeItem {
  const BadgeItem({
    required this.code,
    required this.title,
    required this.description,
    required this.earned,
    this.earnedAt,
  });

  final String code;
  final String title;
  final String description;
  final bool earned;
  final String? earnedAt;

  IconData get iconData {
    return switch (code) {
      'first_blood' => Icons.bolt_rounded,
      'streak_7' || 'streak_14' || 'streak_30' => Icons.local_fire_department_rounded,
      'photo_pro' => Icons.camera_alt_rounded,
      'comeback' => Icons.replay_rounded,
      'early_bird' => Icons.wb_sunny_rounded,
      'boss_slayer' => Icons.workspace_premium_rounded,
      _ => Icons.military_tech_rounded,
    };
  }

  factory BadgeItem.fromJson(Map<String, dynamic> json) {
    return BadgeItem(
      code: json['code'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      earned: (json['earned'] as bool?) ?? false,
      earnedAt: json['earned_at'] as String?,
    );
  }
}
