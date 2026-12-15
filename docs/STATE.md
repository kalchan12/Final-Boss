# STATE.md — Living project state

**The agent must update this file at the end of every task.** Keep it short and current. Read it first in every session.

## Current status
- **Phase:** 10 + Post-Phase 10 Polish & Logic Integrity — COMPLETE
- **Last updated by:** Lead Engineer Agent / 2026-12-15
- **Next action:** Create Supabase project, apply migrations `0001`–`0026` + Edge Functions (`create-student`, `manage-student`), insert a mentor invite code hash in `mentor_invite_codes`, and test on an Android device/tablet

## Project summary
Final Boss: Android app (Flutter + Supabase) that turns studying into a competitive game for two 11th graders and their mentor. Server-side XP/streaks/score. See `PLAN.md`.

## Environment
- Flutter version: `Flutter 3.47.7` (stable) / `Dart 3.13.5`
- Supabase project: (dev project ref — not yet linked; no keys here)
- Test devices: (pending Android device/emulator test)
- How to run: `flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`
- How to apply migrations (when Supabase project is ready, run in order in **SQL Editor** or `supabase db push`):
  1. `supabase/migrations/0001_init.sql`
  2. `supabase/migrations/0002_phase1_rpcs.sql`
  3. `supabase/migrations/0003_phase1_home_rpc.sql`
  4. `supabase/migrations/0004_phase1_submit_work.sql`
  5. `supabase/migrations/0005_phase1_review_submission.sql`
  6. `supabase/migrations/0006_phase1_leaderboard.sql`
  7. `supabase/migrations/0007_phase1_mentor_overview.sql`
  8. `supabase/migrations/0008_phase2_quest_score.sql`
  9. `supabase/migrations/0009_phase2_final_sprint.sql`
  10. `supabase/migrations/0010_phase2_mock_tests.sql`
  11. `supabase/migrations/0011_phase2_daily_quests.sql`
  12. `supabase/migrations/0012_phase2_level_titles.sql`
  13. `supabase/migrations/0013_phase2_badges.sql`
  14. `supabase/migrations/0014_phase2_weekly_prizes.sql`
  15. `supabase/migrations/0015_phase2_double_xp.sql`
  16. `supabase/migrations/0016_phase2_student_detail.sql`
  17. `supabase/migrations/0017_phase3_question_bank.sql`
  18. `supabase/migrations/0018_phase4_game_lock.sql`
  19. `supabase/migrations/0019_phase7_xp_history_and_weekly_progress.sql`
  20. `supabase/migrations/0020_phase8_mentor_controls.sql`
  21. `supabase/migrations/0021_weekly_prize_money.sql`
  22. `supabase/migrations/0022_submission_work_source.sql`
  23. `supabase/migrations/0023_checkin_elapsed_and_logic_guards.sql`
  24. `supabase/migrations/0024_student_self_registration.sql`
  25. `supabase/migrations/0025_multi_role_registration_and_parent.sql`
  26. `supabase/migrations/0026_cross_role_polish_and_avatars.sql`
  27. Deploy Edge Functions `supabase/functions/create-student/index.ts` and `supabase/functions/manage-student/index.ts`, and insert a mentor invite code hash into `public.mentor_invite_codes`.
  28. Run `supabase/tests/0001` through `0006` to verify RLS and RPG rules (roll back automatically).

## Done
- Updated project docs (`AGENT.md`, `ARCHITECTURE.md`, `MASTER_PROMPT.md`, `PLAN.md`, `STATE.md`) to use the app name **Final Boss**
- Created Android-only Flutter project `final_boss` (`minSdk 24`, package `com.finalboss.app`, `allowBackup="false"`, `usesCleartextTraffic="false"`)
- Added and pinned dependencies from `ARCHITECTURE.md` using latest stable versions from pub.dev
- Bundled `Baloo2.ttf` and `Nunito.ttf` in `assets/fonts/` for offline typography
- Created feature-first folder structure, `lib/core/strings.dart`, `Result<T>` helper, and `DESIGN.md` tokens/theme
- Added placeholder shared widgets (`XpBar`, `StreakFlame`, `GameCard`, `BigButton`, `EmptyState`)
- Configured `go_router` with stubbed role redirect and Student (`Home`, `Plan`, `Arena`, `Profile`) and Mentor (`Dashboard`, `Review`, `Students`) placeholder shells
- Configured Supabase init via `--dart-define=SUPABASE_URL=...` and `SUPABASE_ANON_KEY=...`, plus `.gitignore` and `.env.example`
- Created `supabase/migrations/0001_init.sql` (Phase 1 + Phase 2 tables, `image_hash` column from `SECURITY.md`, indexes, helper functions, RLS policies, private `submissions` storage bucket, and `game_config` seed)
- Passed `flutter analyze` (0 issues) and widget smoke tests (`test/widget_test.dart`)
- Moved all agent and project spec files into `docs/` (`docs/AGENT.md`, `docs/STATE.md`, etc.)
- **Phase 1, Task 1 (Auth):** Added `UserProfile` model, `SupabaseAuthRepository` (reads `profiles.role`, clears `SharedPreferences` on sign-out, maps friendly errors), `AuthController`, email/password `LoginScreen` (no public sign-up, 8-char password check), and real `go_router` role redirect + `/splash` bootstrap; 6 tests pass, `flutter analyze` clean
- **Phase 1, Task 2 (Create Student):** Added `supabase/functions/create-student/index.ts` (code-only; verifies mentor JWT, creates auth user + `profiles` + `student_settings` + `streaks` with rollback), `MentorStudentRepository`, `MentorStudentsScreen`, and `AddStudentScreen` (default 50-day exam date); 10 tests pass, `flutter analyze` clean
- **Phase 1, Task 3 (Subjects):** Added `Subject` model, `SupabaseSubjectRepository`, `MentorSubjectsScreen` (with one-tap 6 starter subjects: English, Math, Physics, Chemistry, Biology, IT), and reusable `SubjectPicker`; 13 tests pass, `flutter analyze` clean
- **Phase 1, Task 4 (Plan):** Added `DateHelpers`, `StudyBlock`, `SupabasePlanRepository`, `PlanScreen` (Mon–Sun week strip, subject color accents, read-only past days), and `StudyBlockEditorSheet` (with 4-week repeat `series_id`); 15 tests pass, `flutter analyze` clean
- **Phase 1, Tasks 5 & 7 (XP, Check-in & Streak RPCs):** Added `supabase/migrations/0002_phase1_rpcs.sql` (code-only) implementing `cfg_num`, `level_for_xp`, `xp_for_level`, internal `award_xp` (dedupe, double-XP window, 100 auto-XP cap), `sync_streak` (auto-freezes, conversion XP), `start_check_in` (-10/+30 min window), and `complete_check_in` (80% server-elapsed check, max 3 XP blocks/day, +5 first-block bonus, milestone freezes)
- **Phase 1, Task 6 (Study Session & RewardPopup):** Added `CheckInRepository`, `StudySessionScreen` (server-synced countdown ring, Done disabled until 80% time passes), and `RewardPopup` (confetti, XP count-up, level-up & freeze banners); 17 tests pass, `flutter analyze` clean
- **Phase 1, Task 8 (Home HUD):** Added `supabase/migrations/0003_phase1_home_rpc.sql` (`get_home_summary` calling `sync_streak`), cache-first `SupabaseHomeRepository` (`SharedPreferences`), `CountdownPill`, `OfflineBanner`, and full `StudentHomeScreen`; 20 tests pass, `flutter analyze` clean
- **Phase 1, Task 9 (Submissions):** Added `supabase/migrations/0004_phase1_submit_work.sql` (`submit_work` RPC with 20/day cap & duplicate `image_hash` check), `ImageProcessor` (max 1600px, quality 85, EXIF stripped, SHA-256), private bucket upload, and `UploadWorkScreen` + history; 22 tests pass, `flutter analyze` clean
- **Phase 1, Task 10 (Mentor Review Queue):** Added `supabase/migrations/0005_phase1_review_submission.sql` (`review_submission` RPC awarding 20 + 0–30 bonus XP), `MentorReviewRepository` (60s signed URLs), and `MentorReviewScreen` (pinch-zoom, bonus slider, quick chips, auto-advance); 23 tests pass, `flutter analyze` clean
- **Phase 1, Task 11 (Arena):** Added `supabase/migrations/0006_phase1_leaderboard.sql` (`get_leaderboard` RPC with Monday–Sunday week in `Africa/Addis_Ababa`, privacy-safe nicknames/avatars, tie-breaks), `ArenaRepository`, `RivalryCard`, and `ArenaScreen`; 24 tests pass, `flutter analyze` clean
- **Phase 1, Task 12 (Mentor Dashboard):** Added `supabase/migrations/0007_phase1_mentor_overview.sql` (`get_mentor_overview` RPC), `MentorDashboardRepository`, and `MentorDashboardScreen` (Quest Score, streak, weekly XP, last active, pending review dot); 26 tests pass, `flutter analyze` clean
- **Phase 1, Task 13 (SQL Tests & Profile Stats):** Added `supabase/tests/0001_phase1_rls_and_rpcs_test.sql` (level math, RLS isolation, no client XP writes, dedupe, auto-XP cap, freezes & conversion XP, check-in window & 80% rule, duplicate `image_hash`, mentor isolation) and wired student stats into `ProfileScreen`
- **Phase 2, Task 1 (Quest Score):** Added `supabase/migrations/0008_phase2_quest_score.sql` (`get_quest_score` RPC with Effort/Readiness/tip), `QuestScore` model, `ProfileRepository`, `QuestScoreCard` two-segment ring widget, and wired into `ProfileScreen`; 28 tests pass, `flutter analyze` clean
- **Phase 2, Task 2 (Exam Countdown & Final Sprint):** Added `supabase/migrations/0009_phase2_final_sprint.sql` (adds `is_final_sprint`, `daily_target_blocks`, `today_done_blocks` to `get_home_summary`), updated `CountdownPill` and `StudentHomeScreen` Final Sprint HUD banner; 29 tests pass, `flutter analyze` clean
- **Phase 2, Task 3 (Mock Tests & Boss Bonus):** Added `supabase/migrations/0010_phase2_mock_tests.sql` (`add_mock_test` RPC with +25 Boss Bonus when beating previous score, and updated `get_mentor_overview` to reuse `get_quest_score`), `MockTestRepository`, `AddMockTestSheet`, and `MentorStudentDetailScreen`; 30 tests pass, `flutter analyze` clean
- **Phase 2, Task 4 (Daily Quests & Mystery Chest):** Added `supabase/migrations/0011_phase2_daily_quests.sql` (`sync_daily_quests` + `open_daily_chest` RPCs + updated `get_home_summary`), `DailyQuest`, `QuestsRepository`, `QuestTile`, and `MysteryChestCard`; 31 tests pass, `flutter analyze` clean
- **Phase 2, Task 5 (Levels & Titles):** Added `supabase/migrations/0012_phase2_level_titles.sql` (`level_title`), `LevelTitles`, rank chip on `ProfileScreen`, and rank celebration in `RewardPopup`; 33 tests pass, `flutter analyze` clean
- **Phase 2, Task 6 (Starter Badges):** Added `supabase/migrations/0013_phase2_badges.sql` (seeded 8 starter badges excluding Night Owl, `evaluate_badges` hooked into `award_xp`, `get_badges` RPC), `BadgeItem`, `BadgesGrid` on `ProfileScreen`; 34 tests pass, `flutter analyze` clean
- **Phase 2, Task 7 (Weekly Prizes):** Added `supabase/migrations/0014_phase2_weekly_prizes.sql` (`set_weekly_prize`, `award_weekly_prize`, updated `get_leaderboard`), `WeeklyPrize` banner in `ArenaScreen`, and `MentorSettingsScreen` tab; 37 tests pass, `flutter analyze` clean
- **Phase 2, Task 8 (Double-XP Window):** Added `supabase/migrations/0015_phase2_double_xp.sql` (`set_double_xp`, `get_double_xp_status`, `double_xp_active` in `get_home_summary`), Double-XP switch in `MentorSettingsScreen`, `2X XP ACTIVE` badge on Home, and transparent `Material` in `GameCard`; 37 tests pass, `flutter analyze` clean
- **Phase 2, Task 9 (Local Notifications):** Added `NotificationPlanner` (quiet hours 21:30–06:30, max 2/day, streak-at-risk at 19:30), `LocalStudyNotificationService` (`flutter_local_notifications` v23 + `timezone`), `POST_NOTIFICATIONS` permission, and unit tests; 40 tests pass, `flutter analyze` clean
- **Phase 2, Task 10 (Mentor Student Detail):** Added `supabase/migrations/0016_phase2_student_detail.sql` (`get_student_detail`, `update_student_settings`), `AdherenceHeatmapCard`, `MockScoreChartCard`, upcoming schedule, XP history, and exam/baseline settings in `MentorStudentDetailScreen`; 41 tests pass, `flutter analyze` clean
- **Phase 3, Task 1 (Animations, Haptics, Sounds, Reduce Motion):** Added `AppFeedback` + `soundEnabledProvider` (default off, toggle in `ProfileScreen`), animated `XpBar` fill, finite `StreakFlame` pulse, press-down `BigButton` scale, and `disableAnimations` checks across widgets; 43 tests pass, `flutter analyze` clean

- **Phase 3, Task 2 (Offline queued uploads):** Added `LocalUploadQueueStore` (`path_provider` + `SharedPreferences`), `UploadQueueController`, auto-queueing on offline error in `UploadWorkScreen` with Retry / Retry All / Discard actions, and enabled offline Upload Work FAB on Home; 44 tests pass, `flutter analyze` clean

- **Phase 3, Task 3 (Skeletons & Error States):** Added `SkeletonBox` / `SkeletonCard` / `SkeletonList` and `ErrorState` widgets, replaced raw spinners/inline errors across Student & Mentor screens, disabled silent auto-retry on `mentorStudentsProvider`, and added widget tests; 47 tests pass, `flutter analyze` clean

- **Phase 3, Task 4 (Question Bank & Practice Mode):** Added `supabase/migrations/0017_phase3_question_bank.sql` (code-only `questions` + `question_attempts` tables, strict RLS hiding `correct_index` until submission, `get_practice_questions`, `submit_question_attempt` awarding +5 XP on first right answer), `PracticeRepository`, `MentorQuestionsScreen`, `PracticeScreen`, Home/Profile/Mentor Settings links, and 2 widget tests; 49 tests pass, `flutter analyze` clean

- **Phase 3, Task 5 (Low-End Phone Performance & Small-Screen Audit):** Bounded image decoding (`cacheWidth` on worksheet preview & review viewer), wrapped `CustomPaint` & `InteractiveViewer` in `RepaintBoundary`, confirmed zero infinite tickers, fixed small-screen (`360x640` + `1.3x` font scale) layout overflows across Home HUD (`StreakFlame`, `CountdownPill`, Final Sprint banner), Arena (`RivalryCard`, `_ArenaRow`), and `QuestScoreCard` (`_SegmentRow`); 51 tests pass, `flutter analyze` clean (physical low-end phone check via `flutter run --profile` pending owner device)

- **Phase 3, Task 6 (Signed Release APK & Backup Docs):** Configured R8 minification/shrinking + conditional `android/key.properties` release signing in `android/app/build.gradle.kts`, added `android/app/proguard-rules.pro`, `android/key.properties.example`, and `docs/RELEASE.md` (with `keytool` + 2-copy keystore backup + Supabase apply steps); 51 tests pass, `flutter analyze` clean
- **Phase 4, Task 1 (Kotlin Foreground Watcher & MethodChannel):** Added `AppBlockerAccessibilityService` (`canRetrieveWindowContent="false"`, `TYPE_WINDOW_STATE_CHANGED` package check only, ongoing notification), `GameLockStore`, `MainActivity` `com.finalboss.app/game_lock` MethodChannel, `GameLockBridge` in Flutter, and MethodChannel unit tests
- **Phase 4, Task 2 (Game-Lock Overlay & Daily Question Gate):** Added `/student/game-lock` (`GameLockOverlayScreen`) triggered from `FinalBossApp` lifecycle/native events, `BuiltInLockQuestions` Grade 11 offline fallback, `GameLockController` unlocking until local midnight on right answer or mentor fallback code, and 2 widget tests; 55 tests pass, `flutter analyze` clean
- **Phase 4, Task 3 (Midnight Unlock & Supabase Sync):** Added `supabase/migrations/0018_phase4_game_lock.sql` (code-only `game_lock_settings` with RLS, `get_game_lock_settings`, `sync_game_lock_settings` capping `unlocked_until` at student end-of-day, and 24h fallback code RPCs), `GameLockRepository`, bidirectional sync in `GameLockController`, mentor read-only status + fallback-code card in `MentorStudentDetailScreen`, and 2 unit tests; 57 tests pass, `flutter analyze` clean
- **Phase 4, Task 4 (Device Admin & Parent PIN):** Added `FinalBossDeviceAdminReceiver` + `device_admin_policies.xml` (uninstall protection only, removal guide added to `docs/RELEASE.md`), `ParentPinStore` (salted SHA-256 stored on device so sign-out cannot wipe it), `disableBlockerWithPin` removing Device Admin + disabling lock, and 2 tests; 59 tests pass, `flutter analyze` clean
- **Phase 4, Task 5 (Battery Exemption & Tecno/Infinix/Itel Autostart Setup):** Added `GameLockSetupScreen` (`/student/game-lock-setup`, linked from `ProfileScreen`) with parent privacy notice, PIN configuration, installed-app checklist, Accessibility/Device Admin/Battery Optimization shortcuts, Tecno/Infinix/Itel Phone Master checklist, and widget test; 60 tests pass, `flutter analyze` clean
- **Phase 4, Task 6 (Privacy Review & Phase 3/4 SQL Tests):** Verified `SECURITY.md` section 9 compliance (`canRetrieveWindowContent="false"`, empty `<device-admin />`, ongoing notification, hashed device-only PIN, no analytics/ads SDKs), added `supabase/tests/0002_phase3_and_phase4_rls_test.sql` and `test/features/game_lock/privacy_review_test.dart`; 61 tests pass, `flutter analyze` clean
- **Design Audit & 3 Gen-Z Themes:** Updated `docs/DESIGN.md` with new anti-slop, radius (`12`/`999`), single-font (`Nunito`), and size (`22/18/16/13`) rules; built `AppPalette` `ThemeExtension` with **Navy Dark** (default), **Clean Light**, and **Pinkish** ("for the ladies") all verified >= 4.5:1 text contrast; migrated shared widgets and screens to `context.palette` + `Theme.of(context)`; added `ThemeSelectorCard` in Profile & Mentor Settings; 63 tests pass, `flutter analyze` clean
- **Phase 5, Task 1 (Sign-Out Prefs & Provider Error Surface):** Added `SupabaseAuthRepository.clearUserSessionPrefs` preserving theme/sound/Parent PIN across sign-out while wiping cached user data, disabled Riverpod 3 silent retry on all screen `AsyncNotifierProvider`/`FutureProvider`s, and added `signout_prefs_test.dart`; 65 tests pass, `flutter analyze` clean
- **Phase 5, Task 2 (Account-Scoped Providers & Upload Queue Lock):** Watched `authControllerProvider` profile ID across all student and mentor providers so account switches automatically reload clean data, added `_isFlushing` concurrency lock to `UploadQueueController.retryAll`, and added `account_switch_test.dart`; 67 tests pass, `flutter analyze` clean
- **Phase 5, Task 3 (Lifecycle Timer, Chest Guard, Cross-Tab Sync):** Added `WidgetsBindingObserver` resume refresh in `StudySessionScreen`, `_isOpeningChest` double-tap guard in `StudentHomeScreen`, cross-tab XP/badge/leaderboard invalidation on rewards, auth-ready game-lock trigger in `FinalBossApp`, and `chest_guard_test.dart`; 68 tests pass, `flutter analyze` clean
- **Phase 6, Task 1 (Adaptive NavigationRail & Content Framing):** Added `AppBreakpoints`, `ResponsiveCenter`, `AdaptiveDestination`, and `AdaptiveNavShell` in `lib/shared/widgets/responsive_layout.dart`; updated `_StudentShell` and `_MentorShell` to switch between bottom `NavigationBar` (< 600dp) and themed `NavigationRail` (>= 600dp); framed Student & Mentor single-column flows cleanly with `ResponsiveCenter`, fixed an app-chip Row overflow in `GameLockOverlayScreen`, and added `test/core/layout/tablet_shell_test.dart`; 71 tests pass, `flutter analyze` clean
- **Phase 6, Task 2 (Multi-Column Tablet Views):** Added `ResponsiveTwoColumn` in `lib/shared/widgets/responsive_layout.dart`; updated `StudentHomeScreen`, `ProfileScreen`, `ArenaScreen`, `MentorDashboardScreen` (2-up student grid + `Wrap` footer overflow fix), and `MentorReviewScreen` (side-by-side zoomed worksheet viewer + grading controls) for panes >= 720dp; added `test/core/layout/tablet_screens_test.dart` covering `1024x768` landscape and `800x1280` portrait tablet viewports; 75 tests pass, `flutter analyze` clean
- **Phase 7, Task 1 (Weekly Proof Goal & Student XP History):** Added code-only migration `supabase/migrations/0019_phase7_xp_history_and_weekly_progress.sql` (`get_my_xp_history` RPC and weekly approved submission counts in `get_home_summary`), shared `WeeklyGoalCard` & `XpHistoryCard` widgets (reused across Home, Profile, and Mentor Detail), `HomeSummary` weekly goal fields, `ProfileRepository.fetchMyXpHistory` + `myXpHistoryProvider`, and `xp_history_and_goal_test.dart`; 78 tests pass, `flutter analyze` clean
- **Phase 7, Task 2 (Home Queue Shortcut, Mentor Filters & Router Fallback):** Added offline queued-upload shortcut banner (`Retry All` / `Open Uploads`) on `StudentHomeScreen`, live name/`@nickname` search on `MentorStudentsScreen`, subject `ChoiceChip` filter strip on `MentorQuestionsScreen`, `GoRouter` `errorBuilder` fallback page returning to Home, and `phase7_ux_test.dart`; 82 tests pass, `flutter analyze` clean
- **Phase 8 (Audit Fixes, Theme Migration, Security Controls & UX Polish):**
  - Migrated all remaining hardcoded `AppColors.*` references across `lib/features/**` and `app_router.dart` to `context.palette.*` so Clean Light and Pinkish themes maintain >= 4.5:1 contrast everywhere
  - Fixed cross-tab state sync (`PlanWeekController` now refreshes `HomeController`, XP-earning flows invalidate `myXpHistoryProvider`, `UploadWorkScreen` Try Again preserves `subjectName`, `GameLockController` skips unauthenticated online fetches on login screen)
  - Fixed `DemoStore` level formula (`floor(sqrt(xp/50)) + 1`), quest XP (`10/10/15`), dynamic quest/chest completion, all 8 starter badges, and weekly winner state
  - Formatted raw Postgres `xp_ledger.reason` tokens in `XpHistoryCard` while keeping descriptive strings intact
  - Added `supabase/migrations/0020_phase8_mentor_controls.sql` (`final_exam_score` lock in `update_student_settings` + `get_student_detail`, `get_weekly_prize_status` RPC, `prizes.winner_id` `ON DELETE SET NULL`), Edge Function `supabase/functions/manage-student/index.ts` (mentor password reset + cascade student/storage deletion per `SECURITY.md` §§2 & 8), and `supabase/tests/0003_phase8_mentor_controls_test.sql`
  - Made `MentorStudentsScreen` cards tappable to open `MentorStudentDetailScreen`; added weekly worksheet target stepper, final exam score lock UI, password reset, and student deletion in `MentorStudentDetailScreen`; added current prize/winner display + confirmation dialog in `MentorSettingsScreen`; added true within-level `XpBar` progress, `PlanScreen` delete confirmation & pull-to-refresh, `MentorReviewScreen` refresh button & timestamp, `UploadWorkScreen` pull-to-refresh, and `StudySessionScreen` leave confirmation
- **Phase 9 (Premium UI & Card Craft Polish):**
  - Redesigned `GameCard` (`lib/shared/widgets/game_card.dart`) replacing blunt full-bleed top stripes with semantic `GameCardAccent` styles (`topGlow`, `leftBar`, `halo`), subtle tonal surface gradients, light-mode ambient elevation, and built-in `onTap` ripple support; refined `AppTheme` sheet/appbar/chip styling (`lib/core/theme/app_theme.dart`)
  - Added reusable UI primitives `AppIconBadge`, `StatusPill`, and `SectionHeader` (`lib/shared/widgets/app_icon_badge.dart`) eliminating generic `CircleAvatar` + raw `Chip` boilerplate
  - Upgraded `XpBar`, `QuestTile` (with inline progress bars), `MysteryChestCard`, `RivalryCard` (podium + VS emblem + banner), `ThemeSelectorCard` (live miniature palette preview tiles), `BadgesGrid` (intrinsic 2-column medal cards resilient at `1.3x` font scale), `WeeklyGoalCard`, `XpHistoryCard`, `RewardPopup`, `QuestScoreCard`, `EmptyState`, and `ErrorState`
  - Polished Student screens (`LoginScreen`, `StudentHomeScreen`, `PlanScreen`, `ArenaScreen`, `ProfileScreen`, `StudySessionScreen`, `UploadWorkScreen`, `PracticeScreen`) and Mentor screens (`MentorDashboardScreen`, `MentorReviewScreen`, `MentorStudentsScreen`, `MentorSettingsScreen`, `MentorSubjectsScreen`) across Navy Dark, Clean Light, and Pinkish presets; added `test/shared/widgets/card_polish_test.dart`; 87 tests pass, `dart analyze` clean
- **Phase 10 (Weekly Money Prize & Fast Cold Start):**
  - Added `supabase/migrations/0021_weekly_prize_money.sql` adding `prizes.reward_amount_etb` and surfacing `weekly_prize` (money pot + winner) directly in `get_home_summary`, `get_leaderboard`, `set_weekly_prize`, `award_weekly_prize`, and `get_weekly_prize_status`
  - Built shared `WeeklyPrizeCard` (`lib/shared/widgets/weekly_prize_card.dart`) shown on both `StudentHomeScreen` and `ArenaScreen`, plus cash amount input and quick-pot Birr chips (`100/200/500/1000 Birr`) in `MentorSettingsScreen` and `DemoStore`
  - Improved startup speed via `AppStartupCache` (`lib/core/utils/startup_cache.dart`) preloading `SharedPreferences` + active theme concurrently with `Supabase.initialize` in `main.dart`, cache-first `UserProfile` session restore (`CachedAuthProfileReader` + 6s/8s network timeouts), lazy Game Lock question fetching (`GameLockOverlayScreen`), and a clean shield loading screen; added `test/features/arena/weekly_money_and_startup_test.dart`; 91 tests pass, `dart analyze` clean
- **Profile Remake, Bigger Arena Stage & Declutter:**
  - Remade `ProfileScreen` (`lib/features/profile/presentation/profile_screen.dart`) with a centered hero crest + 3-stat strip (`Total XP`, `Streak`, `Best`), consolidated Practice/Game Lock/Sound into one grouped list card, compacted `BadgesGrid` into a unified trophy shelf, and made `XpHistoryCard` collapsible (4 rows by default)
  - Enlarged `RivalryCard` (`lib/shared/widgets/rivalry_card.dart`) into a full Arena stage with large fighter crests, gold leader crown, proportional tug-of-war XP battle bar, and simplified `ArenaScreen` standings below into one clean hairline list card (`_SimpleStandingRow`); trimmed redundant pills on `QuestTile` and `MentorDashboardScreen`; 91 tests pass, `dart analyze` clean
- **Final Boss Branding Cleanup:** Replaced `'Student HUD'` / `'Home HUD'` user-facing copy with `'Final Boss'` across `AppStrings` and added the shield crest emblem next to `'Final Boss'` in `StudentHomeScreen` AppBar (`lib/core/strings.dart`, `lib/features/home/presentation/student_home_screen.dart`); updated `home_test.dart`; 91 tests pass, `dart analyze` clean
- **Submission Work Source Sync:** Added `WorkSource` (`school_worksheet`, `mentor_worksheet`, `student_question`) in `supabase/migrations/0022_submission_work_source.sql`, `Submission`, `QueuedSubmission`, `UploadWorkScreen` (source `ChoiceChip` selector + adaptive note hint + history badge + Try Again restore), `PendingReviewItem`, `MentorReviewScreen` (synced color-coded `StatusPill` badge + question help prompt), and `DemoStore`; updated submission and review tests; 91 tests pass, `dart analyze` clean
- **Business Logic & Timer Integrity Fixes:**
  - Added code-only migration `supabase/migrations/0023_checkin_elapsed_and_logic_guards.sql` adding `check_ins.actual_seconds`, capturing real studied duration capped at `duration_min`, blocking completions past the session window, adding `guard_checked_in_study_block` trigger preventing students from altering/deleting blocks after check-in starts, validating `submit_work` subject ownership against caller's mentor, and returning `actual_minutes` in `get_home_summary`
  - Fixed `DemoStore.startDemoCheckIn` / `completeDemoCheckIn` (removed 85% pre-advance cheat, enforced real elapsed >= 80%, blocked duplicate completions, capped daily block XP at 3/day, rejected past/started block edits & deletes) and surfaced `StateError` failures in `UnconfiguredCheckInRepository` & `UnconfiguredPlanRepository`
  - Upgraded `StudySessionScreen` from mutable wall-clock math to a monotonic `Stopwatch` seeded and resynced from `serverNow` on `AppLifecycleState.resumed`; surfaced `actualMinutes` in `RewardPopup` and `_TodayBlockCard`, and locked Edit/Delete buttons in `PlanScreen` once a block is started/done
  - Added `test/features/checkin/business_logic_guards_test.dart`; 97 tests pass, `dart analyze` clean
- **Student Home Executive Summary Redesign:**
  - Put `FeaturedHomeCarousel` (`132dp` base height) cleanly at the top, followed by one unified `_CompactHudSummaryCard` (identity, `XpBar`, `StreakFlame`, `CountdownPill`, and inline `_FinalSprintStrip`) instead of placing level/streak headers above the hero
  - Collapsed today's study blocks into a single `GameCard` of hairline-separated `_TodayBlockRow`s (`Full Week` link + compact empty state), and consolidated `DailyQuests`, `MysteryChestCard(grouped: true)`, and `WeeklyGoalCard(grouped: true)` into one unified summary `GameCard` (4 cards total instead of 9+); verified on `360x640` at `1.3x` font scale and `1024x768` tablet with 97/97 tests passing and `dart analyze` clean
- **Documentation & README Sync:** Replaced starter `README.md` with full project documentation and synchronized `docs/` (`ARCHITECTURE.md`, `DATABASE.md`, `DESIGN.md`, `GAMIFICATION.md`, `PLAN.md`, `RELEASE.md`, `SECURITY.md`, `STATE.md`) with the current codebase and migrations `0001`–`0023`
- **Modern Login Redesign:** Streamlined `LoginScreen` (`lib/features/auth/presentation/login_screen.dart`) into a cleaner single-card form (`AppBreakpoints.formMaxWidth`, `GameCardAccent.none`), removed top tagline pill and demo notice card clutter, added animated inline error banner (`_InlineErrorBanner`), and moved offline preview role actions below a clean divider (`AppStrings.demoModeLabel`)
- **Student Self-Registration:** Added `RegisterScreen` (`/register`), shared `AuthBrandHeader` & `AuthStatusBanner` (`lib/features/auth/presentation/auth_widgets.dart`), `StudentRegistrationRepository` + `DemoStore.registerDemoStudent`, and code-only migration `0024_student_self_registration.sql` (`list_available_mentors`, `is_nickname_available`, `complete_student_registration` enforcing `role = 'student'` linked to selected/default mentor) + `supabase/tests/0004_student_registration_test.sql`
- **2-Page Multi-Role Registration & Parent View:** Upgraded `RegisterScreen` into a 2-step flow (Page 1: `Student` / `Mentor` / `Parent` role dropdown, name, email, password; Page 2: optional EXIF-stripped profile photo upload to private `avatars` bucket, nickname, and role-specific mentor link / mentor invite code / student nickname link), added `AppRole.parent` + read-only `ParentHomeScreen` (`lib/features/parent/`), and added code-only `0025_multi_role_registration_and_parent.sql` + `0005_multi_role_registration_test.sql`
- **Modern Profile Redesign:** Streamlined `ProfileScreen` and its cards for less text and cleaner visual hierarchy: unified `_ProfileHeroCard` (single avatar crest + `XpBar` + inline 3-stat footer), simplified `QuestScoreCard` (ring + 2 progress bars + hairline tip), horizontal scrollable medal shelf in `BadgesGrid`, compact swatch pills in `ThemeSelectorCard`, single-line action/sound rows, and 3-row default `XpHistoryCard`
- **Mentor Workspace UI/UX Overhaul:** Added `_CohortPulseCard` KPI summary strip (`Reviews` triage jump, `Avg Score`, `On Streak`) to `MentorDashboardScreen` with clean circular-avatar student cards; unified `MentorReviewScreen` into 2 clean hairline panels (photo viewport + combined context/grading card); consolidated `MentorStudentsScreen` into a single hairline roster card without duplicate bottom CTAs; grouped `MentorSettingsScreen` into Prize/Winner + Boost/Tools + Theme cards; and calmed chart card borders in `student_detail_charts.dart`
- **Cross-Role Architecture & Avatar Sync:** Added code-only migration `0026_cross_role_polish_and_avatars.sql` + `supabase/tests/0006_cross_role_integration_test.sql` (cohort avatar read policy `avatars_select_authorized`, `link_parent_to_student`, `avatar_path` in Home/Arena/Mentor/Parent RPCs, `mentor_display_name`/`mentor_nickname` and unlinked response in `get_parent_overview`); added shared `UserAvatar` widget integrated across Student Profile (with live upload/remove photo sheet), Arena rivalry cards, Mentor dashboard/roster, and Parent Home; added `ParentHomeScreen` unlinked recovery, Switch Student dialog, and Theme bottom sheet; fixed `studentDetailProvider`/`studentMockTestsProvider` auth scoping, cross-role Riverpod invalidations, and `DemoStore` active-user sync (`flutter analyze` clean, 108 unit/widget tests pass)

## In progress
- (none)

## Next up (from PLAN.md)
- Client-side Phases 0–10 and follow-up polish/logic/registration/cross-role architecture are complete. Ready for Supabase project creation, applying migrations `0001`–`0026`, and deploying `create-student` + `manage-student`.

## Decisions log
| Date | Decision | Why |
|---|---|---|
| (start) | One Flutter app with mentor and student roles | Simpler to build and maintain than two apps |
| (start) | XP, streaks, Quest Score computed in Postgres functions | Prevents cheating; one source of truth |
| (start) | Lazy streak processing (`sync_streak` on app open) | No cron needed for MVP |
| (start) | Version 1 for two 11th graders only | Keep the first version small |
| (start) | Streak freeze every 5-day milestone (max 2) + conversion XP on loss (`days × 2`, max 150) | Owner's design; conversion kept below earning rate to avoid exploits |
| (start) | Game-lock is Phase 4, one student, with parent present | Hard native work; not core |
| 2026-12-08 | App name is `Final Boss`, Dart package `final_boss`, Android package `com.finalboss.app` | Matches owner's final app name |
| 2026-12-08 | Bundled `Baloo2.ttf` and `Nunito.ttf` in `assets/fonts/` | Works offline without fetching fonts over unreliable internet (`DESIGN.md` / `ARCHITECTURE.md`) |
| 2026-12-08 | Added `submissions.image_hash` unique per student and kept `submissions` writes RPC-only | Enforces `SECURITY.md` duplicate-image and 20/day rate-limit rules (`SECURITY > DATABASE`) |
| 2026-12-08 | Used `Supabase.initialize(publishableKey: Env.supabaseAnonKey)` | `anonKey` parameter is deprecated in `supabase_flutter 2.18.3` |
| 2026-12-08 | Moved agent/spec markdown files into `docs/` | Keeps the Flutter project root clean |
| 2026-12-08 | Confirmed `com.finalboss.app` and deleted `studyquest-agent-pack.zip` | Owner approved package ID and cleanup |
| 2026-12-08 | Starter subjects: English, Math, Physics, Chemistry, Biology, IT | Keeps starter list focused on 6 core subjects (more can be added by mentor) |
| 2026-12-08 | Default exam countdown placeholder: 50 days (adjustable by mentor) | Exact exam date not set yet (~1.5 months away) |
| 2026-12-08 | Weekly prize is decided and announced by mentor | Matches owner's tutoring workflow |
| 2026-12-08 | Keep `weekly_submission_target` default (`3`) for now; mentor decides fairness across different school paces | Owner gives custom questions too; revisit submission target rules at final stage |
| 2026-12-08 | Write Supabase SQL and Edge Functions as code-only files first; deploy & integrate after client side is built and Supabase project is created | Matches owner's workflow preference |
| 2026-12-08 | Adopted 3 Gen-Z themes (`Navy Dark`, `Light`, `Pinkish`) via `ThemeExtension<AppPalette>`, single font `Nunito`, radii `12`/`999`, and 4.5:1 contrast tests | Owner updated `DESIGN.md` rules and requested multi-theme support |

## Open questions (agent: add here instead of guessing)
- [x] App display name -> **Final Boss**
- [x] Confirm Android package ID `com.finalboss.app` -> **Yes**
- [x] Delete `studyquest-agent-pack.zip` -> **Yes** (deleted)
- [x] Subjects list -> Start with **English, Math, Physics, Chemistry, Biology, IT**
- [x] Weekly submission target -> Keep schema default (`3`) for now; revisit at final stage (mentor decides/is fair; students attend different schools with different paces and mentor also assigns custom questions)
- [x] Exam date -> Use ~50-day countdown placeholder for now; mentor updates when exact date is known
- [x] Weekly winner prize -> Mentor decides and announces each week
- [ ] (Reminder for final stage / Phase 2 tuning): Revisit per-student weekly submission target & custom mentor questions with owner (two students have different school paces).

## Known issues
- Not yet run on a physical Android phone or emulator in this session (smoke-tested via `flutter test` only).
- `flutter_local_notifications` and `image_picker` were added to `pubspec.yaml` per `ARCHITECTURE.md`; their Android permissions (`CAMERA`, `POST_NOTIFICATIONS`) are listed in `SECURITY.md`, and `flutter_local_notifications` may also merge `RECEIVE_BOOT_COMPLETED`/`VIBRATE` during Android builds.

## Ideas (not approved yet)
- (empty)

## Security log
- 2026-12-08: Created `0001_init.sql` with RLS enabled on every table, private `submissions` bucket (5 MB, JPEG/PNG), and `image_hash` deduplication. No secrets committed.
- 2026-12-08: Verified Phase 4 Game Lock against `SECURITY.md` section 9 (`canRetrieveWindowContent="false"`, `TYPE_WINDOW_STATE_CHANGED` only, empty `<device-admin />` uninstall guard, ongoing notification, salted SHA-256 device-only Parent PIN, `allowBackup="false"`, `usesCleartextTraffic="false"`, zero analytics/ads SDKs); automated via `privacy_review_test.dart`.
- 2026-12-14: Added `manage-student` Edge Function (mentor-verified JWT + `mentor_id` ownership check for password reset and storage+auth deletion) and `0020_phase8_mentor_controls.sql` (`prizes.winner_id` `ON DELETE SET NULL`), fulfilling `SECURITY.md` sections 2 & 8.
- 2026-12-14: Added `0023_checkin_elapsed_and_logic_guards.sql` (`guard_checked_in_study_block` trigger, `actual_seconds` capture & window expiry in `complete_check_in`, mentor subject ownership check in `submit_work`) plus monotonic `Stopwatch` + server resync on client resume.
