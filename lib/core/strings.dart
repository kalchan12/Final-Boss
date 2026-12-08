/// Centralized UI strings for Final Boss (ready for future localization).
class AppStrings {
  const AppStrings._();

  static const String appName = 'Final Boss';
  static const String appTagline = 'Level up your study streak.';

  // Login placeholder (Phase 0)
  static const String loginTitle = 'Welcome to Final Boss';
  static const String loginSubtitle =
      'Phase 0 scaffold. Real Supabase login arrives in Phase 1.';
  static const String supabaseReady = 'Supabase environment detected';
  static const String supabaseMissing =
      'Supabase keys not set. Pass --dart-define=SUPABASE_URL=... '
      'and --dart-define=SUPABASE_ANON_KEY=...';
  static const String previewStudent = 'Preview Student Shell';
  static const String previewMentor = 'Preview Mentor Shell';
  static const String switchRole = 'Back to Login';

  // Student bottom navigation
  static const String navHome = 'Home';
  static const String navPlan = 'Plan';
  static const String navArena = 'Arena';
  static const String navProfile = 'Profile';

  // Mentor bottom navigation
  static const String navDashboard = 'Dashboard';
  static const String navReview = 'Review';
  static const String navStudents = 'Students';

  // Placeholder screen copy
  static const String studentHomeTitle = 'Student HUD';
  static const String studentHomeSubtitle =
      'Daily XP, streak, and today\'s study blocks will live here.';
  static const String planTitle = 'Study Plan';
  static const String planSubtitle =
      'Weekly study blocks and repeat schedules come in Phase 1.';
  static const String arenaTitle = 'Arena';
  static const String arenaSubtitle =
      'Head-to-head rivalry and weekly leaderboard come in Phase 1.';
  static const String profileTitle = 'Profile';
  static const String profileSubtitle =
      'Quest Score, badges, and stats live here.';

  static const String mentorDashboardTitle = 'Mentor Dashboard';
  static const String mentorDashboardSubtitle =
      'Student overview, Quest Scores, and pending reviews will live here.';
  static const String mentorReviewTitle = 'Review Queue';
  static const String mentorReviewSubtitle =
      'Worksheet photo approval and bonus XP come in Phase 1.';
  static const String mentorStudentsTitle = 'Students';
  static const String mentorStudentsSubtitle =
      'Create accounts, manage subjects, and check details here.';

  // Shared widget labels
  static const String levelPrefix = 'LVL';
  static const String streakDaysLabel = 'day streak';
  static const String freezesLabel = 'freezes';
}
