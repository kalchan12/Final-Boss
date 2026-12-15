import 'dart:math' as math;

import 'package:final_boss/core/utils/date_helpers.dart';
import 'package:final_boss/features/arena/domain/leaderboard_models.dart';
import 'package:final_boss/features/auth/domain/user_profile.dart';
import 'package:final_boss/features/checkin/domain/checkin_models.dart';
import 'package:final_boss/features/game_lock/data/game_lock_repository.dart';
import 'package:final_boss/features/home/domain/home_summary.dart';
import 'package:final_boss/features/mentor/domain/mentor_student_models.dart';
import 'package:final_boss/features/mentor/domain/mock_test_models.dart';
import 'package:final_boss/features/mentor/domain/review_models.dart';
import 'package:final_boss/features/mentor/domain/student_detail_models.dart';
import 'package:final_boss/features/parent/domain/parent_overview.dart';
import 'package:final_boss/features/plan/domain/study_block.dart';
import 'package:final_boss/features/practice/domain/practice_models.dart';
import 'package:final_boss/features/profile/domain/badge_item.dart';
import 'package:final_boss/features/profile/domain/quest_score.dart';
import 'package:final_boss/features/quests/domain/daily_quest.dart';
import 'package:final_boss/features/subjects/domain/subject.dart';
import 'package:final_boss/features/submissions/domain/submission.dart';

/// In-memory interactive preview store used ONLY when Supabase keys are omitted.
/// Real Supabase builds bypass all `Unconfigured*Repository` classes.
class DemoStore {
  DemoStore._() {
    _seed();
  }

  static final DemoStore instance = DemoStore._();

  static const UserProfile _studentProfile = UserProfile(
    id: 'demo-stu-1',
    role: AppRole.student,
    displayName: 'Abebe Kebede',
    nickname: 'FlashAbebe',
    avatarKey: 'lion',
    mentorId: 'demo-mentor-1',
    timezone: 'Africa/Addis_Ababa',
  );

  static const UserProfile _mentorProfile = UserProfile(
    id: 'demo-mentor-1',
    role: AppRole.mentor,
    displayName: 'Coach Dawit',
    nickname: 'CoachDawit',
    avatarKey: 'owl',
    mentorId: null,
    timezone: 'Africa/Addis_Ababa',
  );

  static const UserProfile _parentProfile = UserProfile(
    id: 'demo-parent-1',
    role: AppRole.parent,
    displayName: 'Tigist Kebede',
    nickname: 'MomTigist',
    avatarKey: 'default',
    mentorId: null,
    linkedStudentId: 'demo-stu-1',
    timezone: 'Africa/Addis_Ababa',
  );

  static const String demoMentorInviteCode = 'MENTOR-DEMO';

  UserProfile? currentUser;
  int studentXp = 320;
  int studentStreak = 9;
  int longestStreak = 12;
  int freezes = 2;
  bool chestOpened = false;
  bool doubleXpEnabled = false;
  String weeklyPrizeTitle = 'Weekly Cash Prize';
  int weeklyPrizeAmountEtb = 200;
  String? weeklyPrizeWinnerNickname;
  int weeklyTarget = 3;
  int weeklyApproved = 2;
  double baselineReadiness = 68;
  double? finalExamScore;
  String? examDateIso;

  bool lockEnabled = false;
  List<String> blockedPackages = ['com.kiloo.subwaysurf'];
  int blockedEventCount = 2;

  final List<Subject> subjects = [];
  final List<StudyBlock> blocks = [];
  final Set<String> completedBlockIds = {};
  final Map<String, DateTime> startedCheckInAt = {};
  final Map<String, int> actualCheckInSeconds = {};
  final Map<String, int> awardedCheckInXp = {};
  final List<Submission> submissions = [];
  final List<PendingReviewItem> reviewQueue = [];
  final List<PracticeQuestion> questions = [];
  final Set<String> answeredCorrectQuestionIds = {};
  final Set<String> attemptedQuestionIds = {};
  final List<StudentSummary> students = [];
  final List<MockTest> mockTests = [];
  final List<XpHistoryEntry> xpHistory = [];

  int _idSeq = 100;
  String _nextId(String prefix) => '$prefix-${++_idSeq}';

  void _seed() {
    final today = DateHelpers.dateOnly(DateTime.now());
    final todayIso = DateHelpers.toIsoDate(today);
    final tomorrowIso = DateHelpers.toIsoDate(
      today.add(const Duration(days: 1)),
    );
    examDateIso = DateHelpers.toIsoDate(today.add(const Duration(days: 18)));

    subjects.addAll([
      for (var i = 0; i < Subject.starterSubjects.length; i++)
        Subject(
          id: 'demo-sub-$i',
          mentorId: _mentorProfile.id,
          name: Subject.starterSubjects[i].name,
          colorHex: Subject.starterSubjects[i].colorHex,
          iconKey: Subject.starterSubjects[i].iconKey,
        ),
    ]);

    students.addAll([
      const StudentSummary(
        id: 'demo-stu-1',
        displayName: 'Abebe Kebede',
        nickname: 'FlashAbebe',
        avatarKey: 'lion',
        timezone: 'Africa/Addis_Ababa',
      ),
      const StudentSummary(
        id: 'demo-stu-2',
        displayName: 'Sara Tadesse',
        nickname: 'StarSara',
        avatarKey: 'eagle',
        timezone: 'Africa/Addis_Ababa',
      ),
    ]);

    final now = DateTime.now();
    final nowTime =
        '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}:00';

    blocks.addAll([
      StudyBlock(
        id: 'demo-blk-1',
        studentId: _studentProfile.id,
        subjectId: subjects[1].id, // Math
        title: 'Calculus Derivatives Drills',
        plannedDate: todayIso,
        startTime: nowTime,
        durationMin: 40,
        createdBy: _studentProfile.id,
      ),
      StudyBlock(
        id: 'demo-blk-2',
        studentId: _studentProfile.id,
        subjectId: subjects[2].id, // Physics
        title: 'Electromagnetism Notes & Problems',
        plannedDate: todayIso,
        startTime: '18:00:00',
        durationMin: 45,
        createdBy: _studentProfile.id,
      ),
      StudyBlock(
        id: 'demo-blk-3',
        studentId: _studentProfile.id,
        subjectId: subjects[3].id, // Chemistry
        title: 'Stoichiometry Practice Sheet',
        plannedDate: tomorrowIso,
        startTime: '16:30:00',
        durationMin: 35,
        createdBy: _studentProfile.id,
      ),
    ]);

    submissions.addAll([
      Submission(
        id: 'demo-subm-1',
        studentId: _studentProfile.id,
        storagePath: 'demo/math_sheet.jpg',
        status: SubmissionStatus.approved,
        bonusXp: 15,
        createdAt: now.subtract(const Duration(days: 1)),
        reviewedAt: now.subtract(const Duration(hours: 18)),
        subjectId: subjects[1].id,
        subjectName: 'Math',
        note: 'Solved limits worksheet Q1-Q12.',
        feedback: 'Sharp steps! Keep it up.',
      ),
      Submission(
        id: 'demo-subm-2',
        studentId: _studentProfile.id,
        storagePath: 'demo/physics_sheet.jpg',
        status: SubmissionStatus.pending,
        bonusXp: 0,
        createdAt: now.subtract(const Duration(hours: 3)),
        subjectId: subjects[2].id,
        subjectName: 'Physics',
        note: 'Completed Newton laws exercises.',
      ),
    ]);

    reviewQueue.add(
      PendingReviewItem(
        id: 'demo-subm-2',
        studentId: _studentProfile.id,
        studentName: 'Abebe Kebede',
        studentNickname: 'FlashAbebe',
        storagePath: 'demo/physics_sheet.jpg',
        createdAt: now.subtract(const Duration(hours: 3)),
        subjectName: 'Physics',
        note: 'Completed Newton laws exercises.',
      ),
    );

    questions.addAll([
      PracticeQuestion(
        id: 'demo-q-1',
        subjectId: subjects[1].id,
        subjectName: 'Math',
        subjectColor: subjects[1].colorHex,
        text: 'What is the derivative of f(x) = 3x^2 + 4x?',
        options: const ['6x + 4', '3x + 4', '6x^2 + 4', 'x^3 + 2x^2'],
        correctIndex: 0,
        explanation: 'Power rule: d/dx(3x^2) = 6x and d/dx(4x) = 4.',
      ),
      PracticeQuestion(
        id: 'demo-q-2',
        subjectId: subjects[2].id,
        subjectName: 'Physics',
        subjectColor: subjects[2].colorHex,
        text: 'Which SI unit measures electrical resistance?',
        options: const ['Volt', 'Ampere', 'Ohm', 'Watt'],
        correctIndex: 2,
        explanation: 'Resistance R = V / I is measured in Ohms (Ω).',
      ),
      PracticeQuestion(
        id: 'demo-q-3',
        subjectId: subjects[4].id,
        subjectName: 'Biology',
        subjectColor: subjects[4].colorHex,
        text: 'Which organelle produces ATP via cellular respiration?',
        options: const ['Ribosome', 'Mitochondrion', 'Golgi body', 'Lysosome'],
        correctIndex: 1,
        explanation: 'Mitochondria carry out aerobic ATP synthesis.',
      ),
    ]);

    mockTests.addAll([
      MockTest(
        id: 'demo-mt-1',
        studentId: 'demo-stu-1',
        title: 'Unit 1 Physics Quiz',
        takenOn: DateHelpers.toIsoDate(
          today.subtract(const Duration(days: 10)),
        ),
        scorePct: 68,
        subjectId: subjects[2].id,
        subjectName: 'Physics',
      ),
      MockTest(
        id: 'demo-mt-2',
        studentId: 'demo-stu-1',
        title: 'Midterm Practice Mock',
        takenOn: DateHelpers.toIsoDate(today.subtract(const Duration(days: 3))),
        scorePct: 79,
        subjectId: subjects[1].id,
        subjectName: 'Math',
      ),
    ]);

    xpHistory.addAll([
      XpHistoryEntry(
        amount: 35,
        reason: 'Worksheet approved: Math (+15 bonus)',
        localDay: DateHelpers.toIsoDate(
          today.subtract(const Duration(days: 1)),
        ),
      ),
      XpHistoryEntry(
        amount: 25,
        reason: 'Study check-in: Physics',
        localDay: todayIso,
      ),
    ]);
  }

  static int levelForXp(int xp) {
    final safeXp = math.max(xp, 0);
    return math.sqrt(safeXp / 50.0).floor() + 1;
  }

  static int startXpForLevel(int lvl) {
    final safe = math.max(lvl, 1) - 1;
    return 50 * safe * safe;
  }

  static int nextXpForLevel(int lvl) => startXpForLevel(lvl + 1);

  UserProfile get _activeStudentProfile {
    if (currentUser?.role == AppRole.student) {
      return currentUser!;
    }
    return _studentProfile;
  }

  StudentSummary? get _linkedParentStudent {
    final linkedId = currentUser?.linkedStudentId;
    if (linkedId != null) {
      final found = students.where((s) => s.id == linkedId).firstOrNull;
      if (found != null) return found;
      return null;
    }
    return students.where((s) => s.id == _studentProfile.id).firstOrNull;
  }

  UserProfile signInDemo(String email) {
    final lower = email.toLowerCase();
    if (lower.contains('mentor')) {
      currentUser = _mentorProfile;
    } else if (lower.contains('parent')) {
      currentUser = _parentProfile;
    } else {
      currentUser = _studentProfile;
    }
    return currentUser!;
  }

  UserProfile updateDemoAvatar({String? avatarPath}) {
    final active = currentUser ?? _studentProfile;
    final updated = UserProfile(
      id: active.id,
      role: active.role,
      displayName: active.displayName,
      nickname: active.nickname,
      avatarKey: active.avatarKey,
      avatarPath: avatarPath,
      mentorId: active.mentorId,
      linkedStudentId: active.linkedStudentId,
      timezone: active.timezone,
    );
    currentUser = updated;
    if (active.role == AppRole.student) {
      final idx = students.indexWhere((s) => s.id == active.id);
      if (idx >= 0) {
        final s = students[idx];
        students[idx] = StudentSummary(
          id: s.id,
          displayName: s.displayName,
          nickname: s.nickname,
          avatarKey: s.avatarKey,
          avatarPath: avatarPath,
          timezone: s.timezone,
        );
      }
    }
    return updated;
  }

  UserProfile linkDemoParentToStudent(String studentNickname) {
    final active = currentUser;
    if (active == null || active.role != AppRole.parent) {
      throw const FormatException('Only parents can link a student account.');
    }
    final cleanNick = studentNickname.trim().toLowerCase();
    final match = students
        .where((s) => s.nickname.toLowerCase() == cleanNick)
        .firstOrNull;
    if (match == null) {
      throw const FormatException('No student found with that nickname.');
    }
    final updated = UserProfile(
      id: active.id,
      role: active.role,
      displayName: active.displayName,
      nickname: active.nickname,
      avatarKey: active.avatarKey,
      avatarPath: active.avatarPath,
      mentorId: active.mentorId,
      linkedStudentId: match.id,
      timezone: active.timezone,
    );
    currentUser = updated;
    return updated;
  }

  List<MentorOption> listDemoMentors() => [
    MentorOption(
      id: _mentorProfile.id,
      displayName: _mentorProfile.displayName,
      nickname: _mentorProfile.nickname,
    ),
  ];

  UserProfile registerDemoUser({
    required AppRole role,
    required String displayName,
    required String nickname,
    String? mentorId,
    String? mentorCode,
    String? studentNickname,
    String avatarKey = 'default',
    String? avatarPath,
  }) {
    final cleanName = displayName.trim();
    final cleanNick = nickname.trim();
    final taken =
        students.any(
          (s) => s.nickname.toLowerCase() == cleanNick.toLowerCase(),
        ) ||
        _mentorProfile.nickname.toLowerCase() == cleanNick.toLowerCase() ||
        _parentProfile.nickname.toLowerCase() == cleanNick.toLowerCase();
    if (taken) {
      throw const FormatException(
        'That nickname is already taken. Choose another one.',
      );
    }

    switch (role) {
      case AppRole.student:
        final id = _nextId('demo-stu');
        final resolvedMentorId = mentorId ?? _mentorProfile.id;
        final profile = UserProfile(
          id: id,
          role: AppRole.student,
          displayName: cleanName,
          nickname: cleanNick,
          avatarKey: avatarKey,
          avatarPath: avatarPath,
          mentorId: resolvedMentorId,
          timezone: 'Africa/Addis_Ababa',
        );
        students.add(
          StudentSummary(
            id: id,
            displayName: cleanName,
            nickname: cleanNick,
            avatarKey: avatarKey,
            avatarPath: avatarPath,
            timezone: 'Africa/Addis_Ababa',
          ),
        );
        currentUser = profile;
        return profile;

      case AppRole.mentor:
        if ((mentorCode ?? '').trim() != demoMentorInviteCode) {
          throw const FormatException(
            'Invalid or expired mentor invite code.',
          );
        }
        final profile = UserProfile(
          id: _nextId('demo-mentor'),
          role: AppRole.mentor,
          displayName: cleanName,
          nickname: cleanNick,
          avatarKey: avatarKey,
          avatarPath: avatarPath,
          mentorId: null,
          timezone: 'Africa/Addis_Ababa',
        );
        currentUser = profile;
        return profile;

      case AppRole.parent:
        final cleanStuNick = (studentNickname ?? '').trim().toLowerCase();
        final linked = students
            .where((s) => s.nickname.toLowerCase() == cleanStuNick)
            .firstOrNull;
        if (linked == null) {
          throw const FormatException(
            'No student found with that nickname.',
          );
        }
        final profile = UserProfile(
          id: _nextId('demo-parent'),
          role: AppRole.parent,
          displayName: cleanName,
          nickname: cleanNick,
          avatarKey: avatarKey,
          avatarPath: avatarPath,
          mentorId: null,
          linkedStudentId: linked.id,
          timezone: 'Africa/Addis_Ababa',
        );
        currentUser = profile;
        return profile;
    }
  }

  void _awardXp(int amount, String reason) {
    studentXp += amount;
    xpHistory.insert(
      0,
      XpHistoryEntry(
        amount: amount,
        reason: reason,
        localDay: DateHelpers.toIsoDate(DateTime.now()),
      ),
    );
  }

  HomeSummary buildHomeSummary() {
    final todayIso = DateHelpers.toIsoDate(DateTime.now());
    final lvl = levelForXp(studentXp);
    final subMap = {for (final s in subjects) s.id: s};
    final todayBlocksList = blocks.where((b) => b.plannedDate == todayIso).map((
      b,
    ) {
      final sub = b.subjectId != null ? subMap[b.subjectId] : null;
      final done = completedBlockIds.contains(b.id);
      final started = startedCheckInAt.containsKey(b.id);
      return TodayStudyBlock(
        id: b.id,
        title: b.title,
        plannedDate: b.plannedDate,
        startTime: b.startTime,
        durationMin: b.durationMin,
        subjectId: b.subjectId,
        subjectName: sub?.name,
        subjectColorHex: sub?.colorHex,
        subjectIconKey: sub?.iconKey,
        checkInStatus: done ? 'done' : (started ? 'started' : 'pending'),
        xpAwarded: done ? (awardedCheckInXp[b.id] ?? 25) : 0,
        actualMinutes: ((actualCheckInSeconds[b.id] ?? 0) / 60).floor(),
      );
    }).toList();

    final today = DateHelpers.dateOnly(DateTime.now());
    final tomorrowIso = DateHelpers.toIsoDate(
      today.add(const Duration(days: 1)),
    );
    final tomorrowCount = blocks
        .where((b) => b.plannedDate == tomorrowIso)
        .length;
    final submittedToday = submissions.any(
      (s) =>
          s.studentId == _studentProfile.id &&
          DateHelpers.toIsoDate(s.createdAt) == todayIso,
    );
    final approvedToday = submissions.any(
      (s) =>
          s.studentId == _studentProfile.id &&
          s.status == SubmissionStatus.approved &&
          s.reviewedAt != null &&
          DateHelpers.toIsoDate(s.reviewedAt!) == todayIso,
    );

    final doneCount = todayBlocksList.where((b) => b.isDone).length;
    final daysLeft = examDateIso == null
        ? null
        : DateHelpers.parseIsoDate(examDateIso!)
              .difference(today)
              .inDays
              .clamp(0, 999);

    final q1Done = doneCount >= 1;
    final q2Done = approvedToday;
    final q3PlanTomorrow = todayBlocksList.isEmpty;
    final q3Target = q3PlanTomorrow ? 1 : todayBlocksList.length;
    final q3Progress = q3PlanTomorrow
        ? (tomorrowCount >= 1 ? 1 : 0)
        : doneCount.clamp(0, q3Target);
    final q3Done = q3Progress >= q3Target;
    final allQuestsDone = q1Done && q2Done && q3Done;

    final activeStudent = _activeStudentProfile;
    return HomeSummary(
      nickname: activeStudent.nickname,
      avatarKey: activeStudent.avatarKey,
      avatarPath: activeStudent.avatarPath,
      totalXp: studentXp,
      level: lvl,
      levelStartXp: startXpForLevel(lvl),
      nextLevelXp: nextXpForLevel(lvl),
      streak: studentStreak,
      longestStreak: longestStreak,
      freezes: freezes,
      daysUntilExam: daysLeft,
      isFinalSprint: daysLeft != null && daysLeft <= 14,
      dailyTargetBlocks: 3,
      todayDoneBlocks: doneCount,
      doubleXpActive: doubleXpEnabled,
      weeklySubmissionTarget: weeklyTarget,
      weeklyApprovedSubmissions: weeklyApproved,
      weeklyPrize: WeeklyPrize(
        title: weeklyPrizeTitle,
        rewardAmountEtb: weeklyPrizeAmountEtb,
        weekEnd: DateHelpers.toIsoDate(
          DateHelpers.mondayOfWeek(today).add(const Duration(days: 6)),
        ),
        winnerNickname: weeklyPrizeWinnerNickname,
      ),
      todayBlocks: todayBlocksList,
      dailyQuests: [
        DailyQuest(
          id: 'dq-1',
          kind: 'first_block',
          target: 1,
          progress: q1Done ? 1 : 0,
          xp: 10,
          completed: q1Done,
        ),
        DailyQuest(
          id: 'dq-2',
          kind: 'submit_one',
          target: 1,
          progress: (submittedToday || approvedToday) ? 1 : 0,
          xp: 10,
          completed: q2Done,
        ),
        DailyQuest(
          id: 'dq-3',
          kind: 'finish_all_blocks',
          target: q3Target,
          progress: q3Progress,
          xp: 15,
          completed: q3Done,
          planTomorrowMode: q3PlanTomorrow,
        ),
      ],
      chestReady: allQuestsDone && !chestOpened,
      chestOpened: chestOpened,
    );
  }

  CheckInSession startDemoCheckIn(String blockId) {
    final idx = blocks.indexWhere((b) => b.id == blockId);
    if (idx == -1) {
      throw StateError('Study block not found');
    }
    if (completedBlockIds.contains(blockId)) {
      throw StateError('Check-in already completed');
    }
    final block = blocks[idx];
    final now = DateTime.now().toUtc();
    final startedAt = startedCheckInAt.putIfAbsent(blockId, () => now);
    return CheckInSession(
      id: 'ci-$blockId',
      blockId: blockId,
      startedAt: startedAt,
      serverNow: now,
      durationMin: block.durationMin,
      status: 'started',
    );
  }

  CheckInCompletionSummary completeDemoCheckIn(String blockId) {
    final idx = blocks.indexWhere((b) => b.id == blockId);
    if (idx == -1) {
      throw StateError('Study block not found');
    }
    if (completedBlockIds.contains(blockId)) {
      throw StateError('Check-in already completed');
    }
    final startedAt = startedCheckInAt[blockId];
    if (startedAt == null) {
      throw StateError('Start the study session first');
    }
    final block = blocks[idx];
    final now = DateTime.now().toUtc();
    final elapsedSec = now.difference(startedAt).inSeconds;
    final requiredSec = (block.durationMin * 60 * 0.80).ceil();
    if (elapsedSec < requiredSec) {
      throw StateError(
        'Study at least 80% of the block before completing ($elapsedSec/$requiredSec s)',
      );
    }

    final maxSec = block.durationMin * 60;
    final actualSec = elapsedSec.clamp(0, maxSec);
    final actualMin = (actualSec / 60).floor();
    final doneForDateCount = blocks
        .where(
          (b) =>
              b.plannedDate == block.plannedDate &&
              completedBlockIds.contains(b.id),
        )
        .length;
    final prevLevel = levelForXp(studentXp);
    final rawGain = doubleXpEnabled ? 50 : 25;
    final gained = doneForDateCount < 3 ? rawGain : 0;

    completedBlockIds.add(blockId);
    actualCheckInSeconds[blockId] = actualSec;
    awardedCheckInXp[blockId] = gained;
    if (gained > 0) {
      _awardXp(gained, 'Study check-in completed');
    }
    final newLevel = levelForXp(studentXp);
    return CheckInCompletionSummary(
      xpGained: gained,
      blockXp: gained,
      streakXp: 0,
      totalXp: studentXp,
      level: newLevel,
      levelUp: newLevel > prevLevel,
      streak: studentStreak,
      freezes: freezes,
      freezeEarned: false,
      actualMinutes: actualMin,
      actualSeconds: actualSec,
    );
  }

  ChestReward openDemoChest() {
    final prevLevel = levelForXp(studentXp);
    const gained = 25;
    chestOpened = true;
    _awardXp(gained, 'Daily Mystery Chest opened');
    final newLevel = levelForXp(studentXp);
    return ChestReward(
      xpGained: gained,
      totalXp: studentXp,
      level: newLevel,
      levelUp: newLevel > prevLevel,
    );
  }

  Submission addDemoSubmission({
    required String imageHash,
    String? subjectId,
    String? note,
    WorkSource workSource = WorkSource.schoolWorksheet,
  }) {
    final sub = subjects.where((s) => s.id == subjectId).firstOrNull;
    final id = _nextId('subm');
    final created = DateTime.now();
    final item = Submission(
      id: id,
      studentId: _studentProfile.id,
      storagePath: 'demo/$imageHash.jpg',
      status: SubmissionStatus.pending,
      bonusXp: 0,
      createdAt: created,
      subjectId: subjectId,
      subjectName: sub?.name,
      note: note,
      workSource: workSource,
    );
    submissions.insert(0, item);
    reviewQueue.add(
      PendingReviewItem(
        id: id,
        studentId: _studentProfile.id,
        studentName: _studentProfile.displayName,
        studentNickname: _studentProfile.nickname,
        storagePath: item.storagePath,
        createdAt: created,
        subjectName: sub?.name,
        note: note,
        workSource: workSource,
      ),
    );
    return item;
  }

  ReviewOutcome reviewDemoSubmission({
    required String submissionId,
    required bool approve,
    int bonusXp = 0,
    String? feedback,
  }) {
    reviewQueue.removeWhere((e) => e.id == submissionId);
    final idx = submissions.indexWhere((s) => s.id == submissionId);
    final awarded = approve ? 20 + bonusXp : 0;
    if (idx != -1) {
      final old = submissions[idx];
      submissions[idx] = Submission(
        id: old.id,
        studentId: old.studentId,
        storagePath: old.storagePath,
        status: approve ? SubmissionStatus.approved : SubmissionStatus.rejected,
        bonusXp: bonusXp,
        createdAt: old.createdAt,
        reviewedAt: DateTime.now(),
        subjectId: old.subjectId,
        subjectName: old.subjectName,
        note: old.note,
        workSource: old.workSource,
        feedback: feedback,
      );
    }
    if (approve) {
      weeklyApproved++;
      _awardXp(awarded, 'Worksheet approved (+$bonusXp bonus)');
    }
    return ReviewOutcome(
      id: submissionId,
      status: approve ? 'approved' : 'rejected',
      xpAwarded: awarded,
    );
  }

  int _requireMutableBlockIndex(String blockId) {
    final idx = blocks.indexWhere((b) => b.id == blockId);
    if (idx == -1) {
      throw StateError('Study block not found');
    }
    if (completedBlockIds.contains(blockId) ||
        startedCheckInAt.containsKey(blockId)) {
      throw StateError(
        'Cannot change or delete a study block once check-in has started',
      );
    }
    final today = DateHelpers.dateOnly(DateTime.now());
    final planned = DateHelpers.parseIsoDate(blocks[idx].plannedDate);
    if (DateHelpers.isPastDay(planned, today)) {
      throw StateError('Past study blocks are read-only');
    }
    return idx;
  }

  List<StudyBlock> createDemoBlocks(StudyBlockDraft draft) {
    if (draft.durationMin < 5 || draft.durationMin > 240) {
      throw StateError('Study block duration must be between 5 and 240 min');
    }
    final today = DateHelpers.dateOnly(DateTime.now());
    if (DateHelpers.isPastDay(draft.plannedDate, today)) {
      throw StateError('Cannot schedule study blocks in the past');
    }
    final created = <StudyBlock>[];
    final weeks = draft.repeatWeekly ? 4 : 1;
    final seriesId = draft.repeatWeekly ? _nextId('series') : null;
    for (var w = 0; w < weeks; w++) {
      final date = draft.plannedDate.add(Duration(days: w * 7));
      final activeId = _activeStudentProfile.id;
      final block = StudyBlock(
        id: _nextId('blk'),
        studentId: activeId,
        subjectId: draft.subjectId,
        title: draft.title,
        plannedDate: DateHelpers.toIsoDate(date),
        startTime: draft.startTime,
        durationMin: draft.durationMin,
        seriesId: seriesId,
        createdBy: activeId,
      );
      blocks.add(block);
      created.add(block);
    }
    return created;
  }

  StudyBlock updateDemoBlock({
    required String blockId,
    required StudyBlockDraft draft,
  }) {
    if (draft.durationMin < 5 || draft.durationMin > 240) {
      throw StateError('Study block duration must be between 5 and 240 min');
    }
    final today = DateHelpers.dateOnly(DateTime.now());
    if (DateHelpers.isPastDay(draft.plannedDate, today)) {
      throw StateError('Cannot move a study block into the past');
    }
    final idx = _requireMutableBlockIndex(blockId);
    final existing = blocks[idx];
    final updated = StudyBlock(
      id: blockId,
      studentId: existing.studentId,
      subjectId: draft.subjectId,
      title: draft.title,
      plannedDate: DateHelpers.toIsoDate(draft.plannedDate),
      startTime: draft.startTime,
      durationMin: draft.durationMin,
      seriesId: existing.seriesId,
      createdBy: existing.createdBy,
    );
    blocks[idx] = updated;
    return updated;
  }

  void deleteDemoBlock(String blockId) {
    final idx = _requireMutableBlockIndex(blockId);
    blocks.removeAt(idx);
  }

  QuestionAttemptOutcome submitDemoAttempt({
    required String questionId,
    required int chosenIndex,
  }) {
    final q = questions.firstWhere((e) => e.id == questionId);
    final isCorrect = chosenIndex == (q.correctIndex ?? 0);
    attemptedQuestionIds.add(questionId);
    var xpGained = 0;
    if (isCorrect && !answeredCorrectQuestionIds.contains(questionId)) {
      answeredCorrectQuestionIds.add(questionId);
      xpGained = doubleXpEnabled ? 10 : 5;
      _awardXp(xpGained, 'Practice answer: ${q.subjectName ?? 'General'}');
    }
    return QuestionAttemptOutcome(
      correct: isCorrect,
      correctIndex: q.correctIndex ?? 0,
      explanation: q.explanation ?? 'Nice work!',
      xpGained: xpGained,
      totalXp: studentXp,
      level: levelForXp(studentXp),
    );
  }

  LeaderboardData buildLeaderboard(LeaderboardPeriod period) {
    final studentXpDisplay = period == LeaderboardPeriod.week
        ? studentXp - 140
        : studentXp;
    const saraXpWeek = 145;
    const saraXpTotal = 280;
    final saraXpDisplay = period == LeaderboardPeriod.week
        ? saraXpWeek
        : saraXpTotal;
    final meFirst = studentXpDisplay >= saraXpDisplay;

    final activeStudent = _activeStudentProfile;
    final entries = <LeaderboardEntry>[
      LeaderboardEntry(
        studentId: activeStudent.id,
        nickname: activeStudent.nickname,
        avatarKey: activeStudent.avatarKey,
        avatarPath: activeStudent.avatarPath,
        xp: studentXpDisplay,
        totalXp: studentXp,
        level: levelForXp(studentXp),
        streak: studentStreak,
        longestStreak: longestStreak,
        verifiedWeek: weeklyApproved,
        rank: meFirst ? 1 : 2,
        isMe: true,
      ),
      LeaderboardEntry(
        studentId: 'demo-stu-2',
        nickname: 'StarSara',
        avatarKey: 'eagle',
        xp: saraXpDisplay,
        totalXp: saraXpTotal,
        level: levelForXp(saraXpTotal),
        streak: 6,
        longestStreak: 8,
        verifiedWeek: 1,
        rank: meFirst ? 2 : 1,
        isMe: false,
      ),
    ]..sort((a, b) => a.rank.compareTo(b.rank));

    return LeaderboardData(
      period: period,
      entries: entries,
      weekEnd: DateHelpers.toIsoDate(
        DateHelpers.mondayOfWeek(DateTime.now()).add(const Duration(days: 6)),
      ),
      prize: WeeklyPrize(
        title: weeklyPrizeTitle,
        rewardAmountEtb: weeklyPrizeAmountEtb,
        winnerNickname: weeklyPrizeWinnerNickname,
      ),
    );
  }

  void awardDemoPrize(String studentId) {
    final stu = students.where((s) => s.id == studentId).firstOrNull;
    if (stu != null) {
      weeklyPrizeWinnerNickname = stu.nickname;
    }
  }

  void deleteDemoStudent(String studentId) {
    students.removeWhere((s) => s.id == studentId);
    reviewQueue.removeWhere((r) => r.studentId == studentId);
  }

  List<BadgeItem> buildBadges() => [
    const BadgeItem(
      code: 'first_blood',
      title: 'First Blood',
      description: 'Complete your first study check-in.',
      earned: true,
    ),
    BadgeItem(
      code: 'streak_7',
      title: '7-Day Flame',
      description: 'Reach a 7-day study streak.',
      earned: longestStreak >= 7,
    ),
    BadgeItem(
      code: 'streak_14',
      title: '14-Day Flame',
      description: 'Reach a 14-day study streak.',
      earned: longestStreak >= 14,
    ),
    BadgeItem(
      code: 'streak_30',
      title: '30-Day Flame',
      description: 'Reach a 30-day study streak.',
      earned: longestStreak >= 30,
    ),
    BadgeItem(
      code: 'photo_pro',
      title: 'Photo Pro',
      description: 'Get 10 worksheet photos approved.',
      earned:
          submissions
              .where((s) => s.status == SubmissionStatus.approved)
              .length >=
          10,
    ),
    const BadgeItem(
      code: 'comeback',
      title: 'Comeback',
      description: 'Rebuild to a 3-day streak after losing a streak.',
      earned: false,
    ),
    const BadgeItem(
      code: 'early_bird',
      title: 'Early Bird',
      description: 'Finish 5 check-ins before 07:00 local time.',
      earned: false,
    ),
    const BadgeItem(
      code: 'boss_slayer',
      title: 'Boss Slayer',
      description: 'Beat your previous mock test score 3 times.',
      earned: false,
    ),
  ];

  QuestScore buildQuestScore() => QuestScore(
    total: 74,
    effort: 38,
    readiness: 36,
    consistencyPts: 16,
    streakPts: 9,
    workPts: 13,
    readinessPct: 72,
    isLocked: false,
    tip: 'Complete 1 more block today to hit Effort 40+.',
  );

  StudentDetailData buildStudentDetail() {
    final today = DateHelpers.dateOnly(DateTime.now());
    final adherence = [
      for (var i = 13; i >= 0; i--)
        AdherenceDay(
          date: DateHelpers.toIsoDate(today.subtract(Duration(days: i))),
          planned: 2,
          done: i % 4 == 0 ? 1 : 2,
        ),
    ];
    final upcoming = blocks
        .where((b) => !completedBlockIds.contains(b.id))
        .take(5)
        .map(
          (b) => UpcomingBlock(
            id: b.id,
            title: b.title,
            plannedDate: b.plannedDate,
            startTime: b.startTime,
            durationMin: b.durationMin,
          ),
        )
        .toList();
    return StudentDetailData(
      adherence14d: adherence,
      xpHistory: List.of(xpHistory),
      upcomingBlocks: upcoming,
      settings: StudentDetailSettings(
        examDate: examDateIso,
        weeklySubmissionTarget: weeklyTarget,
        baselineReadiness: baselineReadiness,
      ),
    );
  }

  GameLockRemoteSettings buildGameLockSettings({String? studentId}) =>
      GameLockRemoteSettings(
        studentId: studentId ?? _studentProfile.id,
        enabled: lockEnabled,
        blockedPackages: List.of(blockedPackages),
        blockedEventCount: blockedEventCount,
      );

  ParentOverview buildParentOverview() {
    final student = _linkedParentStudent;
    if (student == null) {
      return const ParentOverview.unlinked();
    }
    final home = buildHomeSummary();
    final detail = buildStudentDetail();
    return ParentOverview(
      isLinked: true,
      studentId: student.id,
      studentDisplayName: student.displayName,
      studentNickname: student.nickname,
      avatarKey: student.avatarKey,
      avatarPath: student.avatarPath,
      mentorDisplayName: _mentorProfile.displayName,
      mentorNickname: _mentorProfile.nickname,
      totalXp: home.totalXp,
      level: home.level,
      levelStartXp: home.levelStartXp,
      nextLevelXp: home.nextLevelXp,
      streak: home.streak,
      longestStreak: home.longestStreak,
      freezes: home.freezes,
      daysUntilExam: home.daysUntilExam,
      isFinalSprint: home.isFinalSprint,
      todayPlannedBlocks: home.todayBlocks.length,
      todayDoneBlocks: home.todayDoneBlocks,
      weeklySubmissionTarget: home.weeklySubmissionTarget,
      weeklyApprovedSubmissions: home.weeklyApprovedSubmissions,
      questScore: buildQuestScore(),
      adherenceLast14: detail.adherence14d,
      recentMockTests: List.of(mockTests),
    );
  }
}
