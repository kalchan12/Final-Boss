/// Domain models for the mentor-written MCQ question bank and practice mode.
class PracticeQuestion {
  const PracticeQuestion({
    required this.id,
    this.subjectId,
    this.subjectName,
    this.subjectColor,
    required this.text,
    required this.options,
    this.attempted = false,
    this.alreadyCorrect = false,
    this.correctIndex,
    this.explanation,
  });

  final String id;
  final String? subjectId;
  final String? subjectName;
  final String? subjectColor;
  final String text;
  final List<String> options;
  final bool attempted;
  final bool alreadyCorrect;

  /// Only populated in mentor bank queries, never before student submission.
  final int? correctIndex;
  final String? explanation;

  PracticeQuestion copyWith({
    bool? attempted,
    bool? alreadyCorrect,
  }) {
    return PracticeQuestion(
      id: id,
      subjectId: subjectId,
      subjectName: subjectName,
      subjectColor: subjectColor,
      text: text,
      options: options,
      attempted: attempted ?? this.attempted,
      alreadyCorrect: alreadyCorrect ?? this.alreadyCorrect,
      correctIndex: correctIndex,
      explanation: explanation,
    );
  }

  factory PracticeQuestion.fromStudentJson(Map<String, dynamic> json) {
    final rawOptions = (json['options'] as List<dynamic>? ?? const []);
    return PracticeQuestion(
      id: json['id'] as String,
      subjectId: json['subject_id'] as String?,
      subjectName: json['subject_name'] as String?,
      subjectColor: json['subject_color'] as String?,
      text: json['text'] as String? ?? '',
      options: rawOptions.map((e) => e.toString()).toList(),
      attempted: json['attempted'] as bool? ?? false,
      alreadyCorrect: json['already_correct'] as bool? ?? false,
    );
  }

  factory PracticeQuestion.fromMentorJson(Map<String, dynamic> json) {
    final rawOptions = (json['options'] as List<dynamic>? ?? const []);
    final subject = json['subjects'] as Map<String, dynamic>?;
    return PracticeQuestion(
      id: json['id'] as String,
      subjectId: json['subject_id'] as String?,
      subjectName: subject?['name'] as String?,
      subjectColor: subject?['color'] as String?,
      text: json['text'] as String? ?? '',
      options: rawOptions.map((e) => e.toString()).toList(),
      correctIndex: (json['correct_index'] as num?)?.toInt(),
      explanation: json['explanation'] as String?,
    );
  }
}

class CreateQuestionInput {
  const CreateQuestionInput({
    this.subjectId,
    required this.text,
    required this.options,
    required this.correctIndex,
    this.explanation,
  });

  final String? subjectId;
  final String text;
  final List<String> options;
  final int correctIndex;
  final String? explanation;

  Map<String, dynamic> toRowJson(String mentorId) => {
    'mentor_id': mentorId,
    'subject_id': subjectId,
    'text': text.trim(),
    'options': options.map((o) => o.trim()).toList(),
    'correct_index': correctIndex,
    'explanation': explanation?.trim().isEmpty ?? true
        ? null
        : explanation!.trim(),
  };
}

class QuestionAttemptOutcome {
  const QuestionAttemptOutcome({
    required this.correct,
    required this.correctIndex,
    required this.explanation,
    required this.xpGained,
    required this.totalXp,
    required this.level,
  });

  final bool correct;
  final int correctIndex;
  final String explanation;
  final int xpGained;
  final int totalXp;
  final int level;

  factory QuestionAttemptOutcome.fromJson(Map<String, dynamic> json) {
    return QuestionAttemptOutcome(
      correct: json['correct'] as bool? ?? false,
      correctIndex: (json['correct_index'] as num?)?.toInt() ?? 0,
      explanation: json['explanation'] as String? ?? '',
      xpGained: (json['xp_gained'] as num?)?.toInt() ?? 0,
      totalXp: (json['total_xp'] as num?)?.toInt() ?? 0,
      level: (json['level'] as num?)?.toInt() ?? 1,
    );
  }
}
