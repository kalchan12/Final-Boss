/// Daily lock challenge model + offline Grade 11 fallback question bank.
class DailyLockQuestion {
  const DailyLockQuestion({
    this.questionId,
    required this.subjectLabel,
    required this.text,
    required this.options,
    required this.fallbackCorrectIndex,
    this.fallbackExplanation,
  });

  /// Non-null when loaded from the mentor's online Supabase bank.
  final String? questionId;
  final String subjectLabel;
  final String text;
  final List<String> options;

  /// Used ONLY when [questionId] is null (offline / empty mentor bank).
  final int? fallbackCorrectIndex;
  final String? fallbackExplanation;
}

/// Computes end-of-local-day (23:59:59.999) epoch ms for midnight auto-relock.
int endOfTodayEpochMs(DateTime now) {
  return DateTime(now.year, now.month, now.day, 23, 59, 59, 999)
      .millisecondsSinceEpoch;
}

/// Built-in Grade 11 review questions used only when offline or before mentor seeds questions.
class BuiltInLockQuestions {
  const BuiltInLockQuestions._();

  static const List<DailyLockQuestion> _bank = [
    DailyLockQuestion(
      subjectLabel: 'Physics',
      text: 'Which SI unit measures electric potential difference?',
      options: ['Ampere', 'Volt', 'Ohm', 'Watt'],
      fallbackCorrectIndex: 1,
      fallbackExplanation:
          'Voltage (potential difference) is measured in Volts (Joule/Coulomb).',
    ),
    DailyLockQuestion(
      subjectLabel: 'Math',
      text: 'What is the slope of the line 2y - 6x = 8?',
      options: ['2', '3', '4', '6'],
      fallbackCorrectIndex: 1,
      fallbackExplanation: 'Rewrite as y = 3x + 4, so the slope m = 3.',
    ),
    DailyLockQuestion(
      subjectLabel: 'Chemistry',
      text: 'What is the pH of a neutral aqueous solution at 25 C?',
      options: ['0', '5', '7', '14'],
      fallbackCorrectIndex: 2,
      fallbackExplanation: 'Pure water at 25 C has [H+] = 10^-7 M, giving pH 7.',
    ),
    DailyLockQuestion(
      subjectLabel: 'Biology',
      text: 'Which organelle produces most ATP via cellular respiration?',
      options: ['Ribosome', 'Golgi body', 'Mitochondrion', 'Lysosome'],
      fallbackCorrectIndex: 2,
      fallbackExplanation: 'Mitochondria carry out aerobic ATP synthesis.',
    ),
    DailyLockQuestion(
      subjectLabel: 'English',
      text: 'Choose the sentence with correct subject-verb agreement.',
      options: [
        'Each of the students have a notebook.',
        'Each of the students has a notebook.',
        'Neither of the answers are clear.',
        'The team are winning their match.',
      ],
      fallbackCorrectIndex: 1,
      fallbackExplanation: '"Each" is singular, so it takes the singular verb "has".',
    ),
    DailyLockQuestion(
      subjectLabel: 'IT',
      text: 'How many bits make 1 byte?',
      options: ['4', '8', '16', '32'],
      fallbackCorrectIndex: 1,
      fallbackExplanation: '1 byte consists of 8 binary bits.',
    ),
  ];

  static DailyLockQuestion forDate(DateTime date, {int offset = 0}) {
    final dayNumber = date.year * 372 + date.month * 31 + date.day + offset;
    final idx = dayNumber.abs() % _bank.length;
    return _bank[idx];
  }
}
