import 'package:final_boss/core/theme/app_tokens.dart';
import 'package:flutter/material.dart';

/// Immutable subject model matching `public.subjects`.
class Subject {
  const Subject({
    required this.id,
    required this.mentorId,
    required this.name,
    required this.colorHex,
    required this.iconKey,
  });

  final String id;
  final String mentorId;
  final String name;
  final String colorHex;
  final String iconKey;

  Color get color => AppColors.fromSubjectHex(colorHex);

  IconData get iconData => iconForKey(iconKey);

  static IconData iconForKey(String key) {
    return switch (key) {
      'calculate' => Icons.calculate_rounded,
      'science' => Icons.science_rounded,
      'biotech' => Icons.biotech_rounded,
      'computer' => Icons.computer_rounded,
      'language' => Icons.menu_book_rounded,
      _ => Icons.book_rounded,
    };
  }

  static const List<({String key, String label})> availableIcons = [
    (key: 'book', label: 'General'),
    (key: 'language', label: 'English'),
    (key: 'calculate', label: 'Math'),
    (key: 'science', label: 'Physics / Chem'),
    (key: 'biotech', label: 'Biology'),
    (key: 'computer', label: 'IT'),
  ];

  static const List<({String name, String colorHex, String iconKey})>
  starterSubjects = [
    (name: 'English', colorHex: '#38BDF8', iconKey: 'language'),
    (name: 'Math', colorHex: '#7C5CFF', iconKey: 'calculate'),
    (name: 'Physics', colorHex: '#FFC845', iconKey: 'science'),
    (name: 'Chemistry', colorHex: '#FF8A3D', iconKey: 'science'),
    (name: 'Biology', colorHex: '#2ED573', iconKey: 'biotech'),
    (name: 'IT', colorHex: '#FF5C7A', iconKey: 'computer'),
  ];

  factory Subject.fromJson(Map<String, dynamic> json) {
    return Subject(
      id: json['id'] as String,
      mentorId: json['mentor_id'] as String,
      name: json['name'] as String,
      colorHex: (json['color'] as String?) ?? '#7C5CFF',
      iconKey: (json['icon'] as String?) ?? 'book',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'mentor_id': mentorId,
    'name': name,
    'color': colorHex,
    'icon': iconKey,
  };
}
