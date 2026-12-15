/// Centralized UI strings for Final Boss (ready for future localization).
class AppStrings {
  const AppStrings._();

  static const String appName = 'Final Boss';
  static const String appTagline = 'Level up your study streak.';

  // Auth & Login
  static const String loginTitle = 'Sign in to play';
  static const String loginSubtitle =
      'Sign in with your account, or create a new one below.';
  static const String registerTitle = 'Create account';
  static const String registerSubtitle = 'Step into Final Boss in two quick steps.';
  static const String registerStep1Label = 'Step 1 of 2 • Account & Role';
  static const String registerStep2Label = 'Step 2 of 2 • Profile & Photo';
  static const String roleLabel = 'I am a';
  static const String roleStudent = 'Student';
  static const String roleMentor = 'Mentor';
  static const String roleParent = 'Parent';
  static const String continueButton = 'Continue';
  static const String previousStepButton = 'Back';
  static const String takePhotoTooltip = 'Take photo';
  static const String registerButton = 'Register';
  static const String creatingAccount = 'Creating account...';
  static const String newUserPrompt = 'New to Final Boss?';
  static const String haveAccountPrompt = 'Already have an account?';
  static const String optionalPhotoTitle = 'Profile photo (optional)';
  static const String optionalPhotoSubtitle =
      'Skip for now or add an avatar photo.';
  static const String addPhotoButton = 'Add Photo';
  static const String changePhotoButton = 'Change Photo';
  static const String removePhotoButton = 'Remove';
  static const String mentorCodeLabel = 'Mentor Invite Code';
  static const String mentorCodeHint = 'Ask your admin for the mentor code';
  static const String mentorCodeRequiredError =
      'Enter the mentor invite code.';
  static const String mentorCodeDemoHint = 'Offline preview code: MENTOR-DEMO';
  static const String studentNicknameLinkLabel = 'Student Arena Nickname';
  static const String studentNicknameLinkHint = 'e.g. FlashAbebe';
  static const String studentNicknameLinkError =
      'Enter your student\'s Arena nickname.';
  static const String mentorSelectLabel = 'Mentor';
  static const String mentorLinkedPrefix = 'Linked mentor: ';
  static const String noMentorsAvailable =
      'No mentor account is available yet. Ask your mentor to register first.';
  static const String registerEmailTaken =
      'An account with that email already exists.';
  static const String registerNicknameTaken =
      'That nickname is already taken. Choose another one.';
  static const String registerInvalidMentorCode =
      'Invalid or expired mentor invite code.';
  static const String registerStudentNotFound =
      'No student found with that nickname.';
  static const String registerCheckEmailNotice =
      'Account created! Check your email to confirm, then log in.';
  static const String registerGenericError =
      'Could not register right now. Please try again.';
  static const String parentOverviewTitle = 'Parent View';
  static const String parentReadOnlyBadge = 'Read-only progress';
  static const String parentTodayBlocksLabel = 'Today\'s blocks';
  static const String parentRecentMocksLabel = 'Recent Mock Tests';
  static const String parentNoMocksYet = 'No mock tests recorded yet.';
  static const String parentLoadError =
      'Could not load student progress right now.';
  static const String parentLinkTitle = 'Link your student';
  static const String parentLinkSubtitle =
      'Enter your student\'s Arena nickname to view their read-only study progress.';
  static const String parentLinkButton = 'Link Student';
  static const String parentSwitchStudentTooltip = 'Switch student';
  static const String parentMentorPrefix = 'Mentor: ';
  static const String changeAvatarTooltip = 'Update profile photo';
  static const String avatarUpdatedMessage = 'Profile photo updated.';
  static const String avatarRemovedMessage = 'Profile photo removed.';
  static const String demoParentButton = 'Preview Parent';
  static const String emailLabel = 'Email';
  static const String emailHint = 'student@example.com';
  static const String passwordLabel = 'Password';
  static const String passwordHint = 'At least 8 characters';
  static const String showPasswordTooltip = 'Show password';
  static const String hidePasswordTooltip = 'Hide password';
  static const String loginButton = 'Log In';
  static const String loggingIn = 'Signing in...';
  static const String signOut = 'Sign out';
  static const String loadingSession = 'Loading Final Boss...';

  // Auth validation & friendly errors
  static const String emailRequiredError = 'Enter your email address.';
  static const String emailInvalidError = 'Enter a valid email address.';
  static const String passwordRequiredError = 'Enter your password.';
  static const String passwordTooShortError =
      'Password must be at least 8 characters.';
  static const String authInvalidCredentials =
      'Wrong email or password. Ask your mentor if you need a reset.';
  static const String authProfileMissing =
      'Your account profile is missing. Ask your mentor for help.';
  static const String authProfileLoadError =
      'Could not load your profile right now. Try again.';
  static const String authGenericError =
      'Could not sign in right now. Please try again.';
  static const String networkOfflineError =
      'No internet connection. Check your network and try again.';

  static const String supabaseMissing =
      'Supabase keys not set. Run with --dart-define=SUPABASE_URL=... '
      'and --dart-define=SUPABASE_ANON_KEY=...';

  // Student bottom navigation
  static const String navHome = 'Home';
  static const String navPlan = 'Plan';
  static const String navArena = 'Arena';
  static const String navProfile = 'Profile';

  // Mentor bottom navigation
  static const String navDashboard = 'Dashboard';
  static const String navReview = 'Review';
  static const String navStudents = 'Students';
  static const String navSettings = 'Settings';

  // Placeholder screen copy
  static const String studentHomeTitle = 'Final Boss';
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
  static const String mentorStudentsEmptyTitle = 'No students yet';
  static const String mentorStudentsSubtitle =
      'Add your two 11th-grade students so they can log in and start studying.';
  static const String addStudentButton = 'Add Student';
  static const String addStudentTitle = 'Create Student Account';
  static const String addStudentSubtitle =
      'Only mentors can create accounts. Share the email and password privately.';
  static const String displayNameLabel = 'Full Name (only you see this)';
  static const String displayNameHint = 'e.g. Abebe Kebede';
  static const String displayNameError = 'Enter at least 2 characters.';
  static const String nicknameLabel = 'Leaderboard Nickname (public in Arena)';
  static const String nicknameHint = 'e.g. FlashAbebe';
  static const String nicknameError = 'Nickname must be 2 to 24 characters.';
  static const String createStudentSubmit = 'Create Student';
  static const String creatingStudent = 'Creating account...';
  static const String studentCreatedSuccess = 'Student account created.';
  static const String loadStudentsError =
      'Could not load students right now. Pull or tap retry.';
  static const String createStudentError =
      'Could not create the student account. Try again.';
  static const String retryButton = 'Retry';
  static const String examCountdownNote =
      'Default exam countdown starts at 50 days (you can change it later).';

  // Subjects
  static const String subjectsTitle = 'Subjects';
  static const String manageSubjectsButton = 'Manage Subjects';
  static const String subjectsEmptyTitle = 'No subjects yet';
  static const String subjectsEmptySubtitle =
      'Add main subjects (English, Math, Physics, Chemistry, Biology, IT) or create custom ones.';
  static const String seedStarterSubjectsButton = 'Add 6 Starter Subjects';
  static const String addSubjectButton = 'Add Subject';
  static const String subjectNameLabel = 'Subject Name';
  static const String subjectNameHint = 'e.g. Physics';
  static const String subjectNameError = 'Enter a subject name (2-40 chars).';
  static const String subjectColorLabel = 'Color';
  static const String subjectIconLabel = 'Icon';
  static const String loadSubjectsError =
      'Could not load subjects right now. Try again.';
  static const String createSubjectError =
      'Could not add that subject right now.';
  static const String duplicateSubjectError =
      'You already have a subject with that name.';
  static const String deleteSubjectError = 'Could not delete that subject.';
  static const String selectSubjectLabel = 'Subject';
  static const String noSubjectsAvailable =
      'Ask your mentor to add subjects first.';

  // Study Plan
  static const String planEmptyTitle = 'No study blocks this day';
  static const String planEmptySubtitle =
      'Tap + Add Block to schedule a study session.';
  static const String planPastReadOnly = 'Past days are read-only.';
  static const String addBlockButton = 'Add Block';
  static const String editBlockTitle = 'Edit Study Block';
  static const String newBlockTitle = 'New Study Block';
  static const String blockTitleLabel = 'What will you study?';
  static const String blockTitleHint = 'e.g. Algebra worksheet ch. 4';
  static const String blockTitleError = 'Enter at least 2 characters.';
  static const String startTimeLabel = 'Start time';
  static const String durationLabel = 'Duration (minutes)';
  static const String repeatWeeklyLabel = 'Repeat weekly (next 4 weeks)';
  static const String saveBlockButton = 'Save Block';
  static const String todayChip = 'Today';
  static const String loadPlanError =
      'Could not load your study plan. Try again.';
  static const String saveBlockError = 'Could not save study block. Try again.';
  static const String deleteBlockError = 'Could not delete block. Try again.';
  static const String pastBlockReadOnlyError =
      'Past study blocks cannot be changed.';

  // Study Session & Check-in
  static const String sessionTitle = 'Study Session';
  static const String sessionMotivation = 'Stay locked in. Finish strong!';
  static const String sessionDoneButton = 'Done';
  static const String sessionCompleting = 'Finishing...';
  static const String sessionCompleteTitle = 'Block Complete!';
  static const String levelUpBanner = 'Level Up!';
  static const String freezeEarnedNotice =
      'Milestone reached: +1 Streak Freeze!';
  static const String awesomeButton = 'Awesome!';
  static const String startSessionError =
      'Could not start this study block right now.';
  static const String completeSessionError =
      'Could not complete this study block right now.';
  static const String startingSession = 'Starting check-in...';
  static const String backButton = 'Go Back';

  // Home HUD
  static const String homeTodayTitle = 'Today\'s Study Blocks';
  static const String homeNoBlocksTitle = 'Nothing planned today';
  static const String homeNoBlocksSubtitle =
      'Head to the Plan tab to add your first study block.';
  static const String goToPlanButton = 'Plan Today';
  static const String startBlockButton = 'Start';
  static const String resumeBlockButton = 'Resume';
  static const String blockDoneLabel = 'Done';
  static const String uploadWorkFab = 'Upload Work';
  static const String offlineBannerText =
      'Offline mode: showing saved info. Connect to start or upload.';
  static const String loadHomeError =
      'Could not refresh Final Boss right now.';
  static const String examCountdownPrefix = 'Exam in';
  static const String examCountdownDays = 'days';

  // Submissions
  static const String uploadTitle = 'Upload Worksheet';
  static const String uploadPrivacyNote =
      'Only photograph your solved worksheet. Do not include faces or personal info.';
  static const String takePhotoButton = 'Camera';
  static const String pickGalleryButton = 'Gallery';
  static const String noteLabel = 'Note (optional)';
  static const String noteHint = 'e.g. Solved exercises 1-10';
  static const String questionNoteHint = 'e.g. Stuck on step 2 of #5';
  static const String workSourceLabel = 'What kind of work?';
  static const String questionReviewHint =
      'Student uploaded a question they need help with.';
  static const String submitWorkButton = 'Send to Mentor';
  static const String submittingWork = 'Uploading...';
  static const String uploadSuccess = 'Sent! Waiting for mentor approval.';
  static const String photoRequiredError =
      'Pick or take a worksheet photo first.';
  static const String photoTooLargeError =
      'Photo is over 5 MB. Try a clearer crop.';
  static const String uploadError = 'Could not upload photo. Try again.';
  static const String loadSubmissionsError =
      'Could not load your submissions. Try again.';
  static const String recentSubmissionsTitle = 'Your Submissions';
  static const String noSubmissionsYet = 'No uploads yet.';
  static const String statusPending = 'Pending';
  static const String statusApproved = 'Approved';
  static const String statusRejected = 'Rejected';
  static const String tryAgainButton = 'Try Again';

  // Mentor Review Queue
  static const String reviewQueueEmptyTitle = 'All caught up!';
  static const String reviewQueueEmptySubtitle =
      'No pending worksheet photos to review right now.';
  static const String approveButton = 'Approve';
  static const String rejectButton = 'Reject';
  static const String bonusXpLabel = 'Bonus XP';
  static const String feedbackLabel = 'Feedback for student';
  static const String feedbackHint = 'Optional note or correction';
  static const List<String> quickFeedbackChips = [
    'Great work',
    'Unclear photo',
    'Redo question 3',
  ];
  static const String loadReviewError =
      'Could not load pending reviews. Try again.';
  static const String reviewActionError =
      'Could not save review right now. Try again.';

  // Arena Leaderboard
  static const String arenaThisWeek = 'This week';
  static const String arenaAllTime = 'All time';
  static const String arenaEmptyTitle = 'No challengers yet';
  static const String arenaEmptySubtitle =
      'Once students join, the head-to-head ranking appears here.';
  static const String loadArenaError =
      'Could not load the Arena leaderboard right now.';
  static const String rivalryTitle = 'Head-to-Head';
  static const String arenaYouBadge = 'YOU';

  // Mentor Dashboard
  static const String mentorDashboardEmptyTitle = 'No students yet';
  static const String mentorDashboardEmptySubtitle =
      'Add your students in the Students tab to track streaks and Quest Scores.';
  static const String loadDashboardError =
      'Could not load the mentor dashboard right now.';
  static const String questScoreLabel = 'Quest Score';
  static const String xpThisWeekLabel = 'this week';
  static const String lastActiveLabel = 'Last active';
  static const String neverActiveLabel = 'Not active yet';

  // Quest Score & Profile (Phase 2)
  static const String effortLabel = 'Effort';
  static const String readinessLabel = 'Readiness';
  static const String consistencyLabel = 'Consistency';
  static const String streakPtsLabel = 'Streak';
  static const String workPtsLabel = 'Work';
  static const String questScoreLocked = 'Final record locked';
  static const String loadQuestScoreError =
      'Could not load Quest Score right now.';
  static const String finalSprintBadge = 'FINAL SPRINT';
  static const String finalSprintTitle = 'Final Sprint Mode';
  static const String finalSprintTargetLabel = 'Daily target';

  // Mock Tests (Phase 2)
  static const String mockTestsTitle = 'Mock Tests';
  static const String addMockTestButton = 'Add Mock Test';
  static const String mockTestTitleLabel = 'Test title';
  static const String mockTestTitleHint = 'e.g. Physics Unit 3 Mock';
  static const String mockTestTitleError = 'Enter at least 2 characters.';
  static const String mockTestScoreLabel = 'Score (%)';
  static const String mockTestScoreError = 'Enter a score between 0 and 100.';
  static const String mockTestNotesLabel = 'Notes (optional)';
  static const String noMockTestsYet = 'No mock tests recorded yet.';
  static const String loadMockTestsError =
      'Could not load mock tests right now.';
  static const String saveMockTestError = 'Could not save mock test right now.';
  static const String bossBonusLabel = 'BOSS BONUS +25 XP!';
  static const String studentDetailTitle = 'Student Detail';

  // Daily Quests & Chest (Phase 2)
  static const String dailyQuestsTitle = 'Daily Quests';
  static const String questWarmUpTitle = 'Warm-up: finish your first block';
  static const String questProofTitle = 'Proof of work: upload 1 worksheet';
  static const String questFullHouseTitle =
      'Full house: finish today\'s blocks';
  static const String questPlanTomorrowTitle =
      'Plan ahead: schedule 1 block for tomorrow';
  static const String chestTitle = 'Mystery Chest';
  static const String chestLockedHint =
      'Finish all 3 quests to unlock 5-25 bonus XP.';
  static const String chestOpenButton = 'Open Chest';
  static const String chestOpenedLabel = 'Opened today! Come back tomorrow.';
  static const String openChestError = 'Could not open the chest right now.';

  // Badges (Phase 2)
  static const String badgesTitle = 'Badges';
  static const String badgeLockedLabel = 'Locked';
  static const String loadBadgesError = 'Could not load badges right now.';

  // Weekly Prizes & Mentor Settings (Phase 2)
  static const String mentorSettingsTitle = 'Mentor Settings';
  static const String weeklyPrizeTitle = 'This Week\'s Cash Prize';
  static const String prizeTitleLabel = 'Prize title';
  static const String prizeTitleHint = 'e.g. Weekly Cash Prize';
  static const String prizeMoneyLabel = 'Cash reward (Birr)';
  static const String prizeMoneyHint = 'e.g. 200';
  static const String prizeMoneyQuickPick = 'Quick cash pot';
  static const String weeklyWinnerTakesLabel = 'Weekly #1 takes home';
  static const String viewArenaButton = 'Arena';
  static const String savePrizeButton = 'Save Weekly Prize';
  static const String prizeSavedMessage = 'Weekly prize saved!';
  static const String announceWinnerTitle = 'Announce Weekly Winner';
  static const String winnerBannerPrefix = 'Winner gets:';
  static const String winnerAnnouncedPrefix = 'Weekly Winner:';
  static const String savePrizeError = 'Could not save prize right now.';

  // Double-XP Window (Phase 2)
  static const String doubleXpTitle = 'Double-XP Window (48h)';
  static const String doubleXpSubtitle =
      'Doubles automatic and verified XP for both students for 48 hours.';
  static const String doubleXpActiveBadge = '2X XP ACTIVE';

  // Local Notifications (Phase 2)
  static const String notifChannelName = 'Study Reminders';
  static const String notifChannelDesc =
      'Friendly study block and streak reminders.';
  static const String notifBlockTitle = 'Time to study!';
  static const String notifStreakTitle = 'Keep your streak alive!';

  // Mentor Student Detail (Phase 2)
  static const String adherence14Title = '14-Day Adherence';
  static const String mockTrendTitle = 'Mock Score Trend';
  static const String upcomingBlocksTitle = 'Upcoming Schedule';
  static const String xpHistoryTitle = 'Recent XP History';
  static const String noXpHistory = 'No XP earned yet.';
  static const String noUpcomingBlocks = 'No upcoming blocks scheduled.';
  static const String studentSettingsTitle = 'Exam & Target Settings';
  static const String baselineReadinessLabel = 'Baseline Readiness (%)';
  static const String examDateLabel = 'Exam Date';
  static const String saveSettingsButton = 'Save Settings';
  static const String settingsSavedMessage = 'Student settings saved.';

  // Feedback & Offline Queue (Phase 3)
  static const String soundEffectsTitle = 'Sound Effects';
  static const String soundEffectsSubtitle =
      'Play subtle clicks and celebration sounds (off by default).';
  static const String queuedOfflineTitle = 'Queued Offline';
  static const String queuedOfflineMessage =
      'No connection. Photo saved offline — tap Retry when online.';
  static const String retryAllButton = 'Retry All';
  static const String discardButton = 'Discard';
  static const String cancelButton = 'Cancel';
  static const String deleteButton = 'Delete';

  // Question Bank & Practice Mode (Phase 3)
  static const String practiceTitle = 'Practice Questions';
  static const String practiceCardTitle = 'Mentor Practice Quiz';
  static const String practiceCardSubtitle =
      'Test yourself on mentor questions (+5 XP on first right answer).';
  static const String startPracticeButton = 'Start Practice';
  static const String practiceEmptyTitle = 'No practice questions yet';
  static const String practiceEmptySubtitle =
      'Ask your mentor to add multiple-choice questions for your subjects.';
  static const String loadPracticeError =
      'Could not load practice questions right now.';
  static const String allSubjectsFilter = 'All';
  static const String nextQuestionButton = 'Next Question';
  static const String correctAnswerBanner = 'Correct!';
  static const String wrongAnswerBanner = 'Not quite — check the answer below.';
  static const String alreadyMasteredTag = 'Mastered';
  static const String manageQuestionsButton = 'Manage Question Bank';
  static const String mentorQuestionsTitle = 'Question Bank';
  static const String addQuestionButton = 'Add Question';
  static const String mentorQuestionsEmptyTitle = 'No questions yet';
  static const String mentorQuestionsEmptySubtitle =
      'Create multiple-choice questions to quiz your students.';
  static const String questionPromptLabel = 'Question Prompt';
  static const String questionPromptError =
      'Write a question (at least 4 characters).';
  static const String optionPrefix = 'Option';
  static const String optionsRequiredError =
      'Provide at least 2 answer choices.';
  static const String correctOptionLabel = 'Correct Answer';
  static const String explanationLabel = 'Explanation (optional)';
  static const String saveQuestionButton = 'Save Question';
  static const String deleteQuestionConfirm = 'Delete this question?';

  // Game Lock (Phase 4)
  static const String gameLockTitle = 'Study Lock Active';
  static const String gameLockSubtitle =
      'Answer today\'s study question to unlock your apps until midnight.';
  static const String gameLockStudyInstead = 'Study Inside Final Boss Instead';
  static const String gameLockUnlockedBanner =
      'Unlocked until midnight! You can open your apps now.';
  static const String gameLockWrongAnswer =
      'Not right yet — read the hint and try another option.';
  static const String gameLockFallbackPrompt =
      'Have a fallback code from your mentor?';
  static const String gameLockFallbackHint = 'Enter mentor fallback code';
  static const String gameLockFallbackSubmit = 'Unlock With Code';
  static const String gameLockFallbackInvalid =
      'That fallback code did not match.';
  static const String gameLockTryAnother = 'Try Another Question';
  static const String gameLockMentorSectionTitle = 'Game Lock (Device Status)';
  static const String gameLockMentorActiveLabel = 'Active on phone';
  static const String gameLockMentorOffLabel = 'Off on phone';
  static const String gameLockBlockedEventsLabel = 'Blocked attempts';
  static const String gameLockIssueFallbackButton = 'Issue 24h Fallback Code';
  static const String gameLockFallbackCodeDialogTitle =
      'One-Time Fallback Unlock Code';
  static const String gameLockSetupTitle = 'Study Lock (Parent Setup)';
  static const String gameLockSetupProfileSubtitle =
      'Optional parent-approved app lock with daily study question.';
  static const String gameLockOpenSetupButton = 'Open Parent Setup';
  static const String gameLockPrivacyNotice =
      'For parent-owned phones only, with a parent/guardian present. '
      'Study Lock reads ONLY the active app package name and never reads text, messages, or keystrokes.';
  static const String gameLockPinTitle = 'Parent PIN (Saved Only On Phone)';
  static const String gameLockPinSetHint = 'Enter 4-8 digits';
  static const String gameLockPinSaveButton = 'Save Parent PIN';
  static const String gameLockPinInvalidError =
      'PIN must be 4 to 8 numbers (digits only).';
  static const String gameLockPinSavedMessage = 'Parent PIN saved on device.';
  static const String gameLockEnableSwitchTitle = 'Enable Study Lock';
  static const String gameLockSelectAppsTitle = 'Select Games & Apps to Lock';
  static const String gameLockNoAppsFound =
      'Open on an Android phone to pick installed apps.';
  static const String gameLockPermissionsTitle = 'Android Protection Steps';
  static const String gameLockAccessibilityStep =
      '1. Turn on Final Boss Accessibility Service';
  static const String gameLockDeviceAdminStep =
      '2. Turn on Device Admin (uninstall protection)';
  static const String gameLockBatteryStep =
      '3. Disable Battery Optimization ("Don\'t optimize")';
  static const String gameLockTecnoGuideTitle =
      'Tecno / Infinix / Itel Autostart Guide';
  static const String gameLockTecnoGuideBody =
      'On HiOS / XOS / itel OS phones:\n'
      '• Open Phone Master -> Toolbox -> Auto-start management -> Enable Final Boss.\n'
      '• Phone Master -> Battery Lab -> Power-saving management -> Set Final Boss to "Don\'t restrict".\n'
      '• In Recent Apps, pull down (or tap lock icon) on Final Boss so Android keeps it running.';
  static const String gameLockEnterPinToTurnOff =
      'Enter Parent PIN to turn off Study Lock';
  static const String gameLockPinWrongError = 'Incorrect Parent PIN.';
  static const String gameLockConfirmPinButton = 'Confirm PIN';

  // App Themes (DESIGN.md)
  static const String themePickerTitle = 'App Theme';
  static const String themePickerSubtitle =
      'Switch between Gen-Z Navy Dark, Clean Light, and Pinkish.';
  static const String themeNavyDarkLabel = 'Navy Dark';
  static const String themeLightLabel = 'Light';
  static const String themePinkishLabel = 'Pinkish';

  // Shared widget labels
  static const String levelPrefix = 'LVL';
  static const String streakDaysLabel = 'day streak';
  static const String freezesLabel = 'freezes';

  // Phase 7 — Weekly goal, XP history, offline shortcut, search & router fallback
  static const String weeklyGoalTitle = 'Weekly Proof Goal';
  static const String weeklyGoalCompleted =
      'Weekly goal hit! Extra proofs still earn bonus XP.';
  static const String weeklyGoalRemaining = 'approved this week';
  static const String loadXpHistoryError = 'Could not load your XP history.';
  static const String openUploadsButton = 'Open Uploads';
  static const String queuedWaitingLabel = 'queued offline';
  static const String queuedUploadedSuffix = 'queued upload(s) finished!';
  static const String queuedRetryFailed =
      'Still offline or failed — check Uploads.';
  static const String searchStudentsHint = 'Search by name or @nickname';
  static const String clearSearchTooltip = 'Clear search';
  static const String noSearchResultsTitle = 'No matching students';
  static const String noSearchResultsSubtitle =
      'Try another name or clear your search.';
  static const String noFilteredQuestionsTitle =
      'No questions for this subject';
  static const String noFilteredQuestionsSubtitle =
      'Add a question or switch back to All.';
  static const String routeNotFoundTitle = 'Page not found';
  static const String routeNotFoundSubtitle =
      'That link does not exist. Head back to your home screen.';
  static const String returnHomeButton = 'Go Back Home';
  static const String demoModeLabel = 'Offline preview';
  static const String demoModeNotice =
      'Offline Preview Mode — tap a role or sign in with any email.';
  static const String demoStudentButton = 'Preview Student';
  static const String demoMentorButton = 'Preview Mentor';

  // Phase 8 — Mentor student controls, prize status & UX polish
  static const String weeklyTargetLabel = 'Weekly worksheet target';
  static const String weeklyTargetHint = 'Approved proofs/week';
  static const String finalExamScoreLabel = 'Final Exam Score (%)';
  static const String finalExamLockHint =
      'Set after the final exam to lock Quest Score as the final record.';
  static const String setFinalExamButton = 'Record Final Exam Score';
  static const String clearFinalExamButton = 'Unlock Final Score';
  static const String studentAccountTitle = 'Account & Privacy';
  static const String resetPasswordButton = 'Reset Password';
  static const String resetPasswordTitle = 'Reset Student Password';
  static const String resetPasswordSuccess = 'Student password updated.';
  static const String resetPasswordError =
      'Could not reset password right now.';
  static const String deleteStudentButton = 'Delete Student Data';
  static const String deleteStudentTitle = 'Delete student permanently?';
  static const String deleteStudentWarning =
      'This deletes the student account, study plan, XP, and all uploaded worksheet photos.';
  static const String deleteStudentSuccess = 'Student deleted.';
  static const String deleteStudentError =
      'Could not delete student right now.';
  static const String confirmWinnerTitle = 'Announce weekly winner?';
  static const String confirmWinnerBodyPrefix = 'Award this week\'s prize to @';
  static const String confirmButton = 'Confirm';
  static const String currentPrizeLabel = 'Current prize';
  static const String currentWinnerLabel = 'Winner announced';
  static const String deleteBlockConfirmTitle = 'Delete study block?';
  static const String deleteBlockConfirmBody =
      'This removes the scheduled block from the study plan.';
  static const String leaveSessionTitle = 'Leave study session?';
  static const String leaveSessionBody =
      'Your timer keeps running on the server until you come back or finish.';
  static const String stayButton = 'Stay';
  static const String leaveButton = 'Leave';
  static const String refreshTooltip = 'Refresh';
}
