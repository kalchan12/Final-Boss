/// Immutable mock test record matching `public.mock_tests`.
class MockTest {
  const MockTest({
    required this.id,
    required this.studentId,
    required this.title,
    required this.takenOn,
    required this.scorePct,
    this.subjectId,
    this.subjectName,
    this.notes,
  });

  final String id;
  final String studentId;
  final String title;
  final String takenOn; // YYYY-MM-DD
  final double scorePct;
  final String? subjectId;
  final String? subjectName;
  final String? notes;

  factory MockTest.fromJson(Map<String, dynamic> json) {
    final subjectObj = json['subjects'];
    final nestedName = subjectObj is Map<String, dynamic>
        ? subjectObj['name'] as String?
        : null;

    return MockTest(
      id: json['id'] as String,
      studentId: json['student_id'] as String,
      title: json['title'] as String,
      takenOn: json['taken_on'] as String,
      scorePct: (json['score_pct'] as num).toDouble(),
      subjectId: json['subject_id'] as String?,
      subjectName: (json['subject_name'] as String?) ?? nestedName,
      notes: json['notes'] as String?,
    );
  }
}

/// Payload for `add_mock_test` RPC.
class AddMockTestInput {
  const AddMockTestInput({
    required this.studentId,
    required this.title,
    required this.takenOn,
    required this.scorePct,
    this.subjectId,
    this.notes,
  });

  final String studentId;
  final String title;
  final String takenOn;
  final double scorePct;
  final String? subjectId;
  final String? notes;
}

/// Outcome returned by `add_mock_test` RPC.
class MockTestOutcome {
  const MockTestOutcome({
    required this.mockTest,
    required this.xpAwarded,
    required this.bossBonus,
  });

  final MockTest mockTest;
  final int xpAwarded;
  final bool bossBonus;

  factory MockTestOutcome.fromJson(Map<String, dynamic> json) {
    return MockTestOutcome(
      mockTest: MockTest.fromJson(json['mock_test'] as Map<String, dynamic>),
      xpAwarded: (json['xp_awarded'] as num?)?.toInt() ?? 0,
      bossBonus: (json['boss_bonus'] as bool?) ?? false,
    );
  }
}
