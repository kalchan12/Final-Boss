# ARCHITECTURE.md

## 1. Overview
```
 Flutter app (Android)                Supabase
┌──────────────────────┐     ┌──────────────────────────────┐
│ Student shell        │     │ Auth (email + password)       │
│ Mentor shell         │◄───►│ Postgres + RLS + RPC funcs    │
│ Riverpod + go_router │     │ Storage (private bucket)      │
│ Local cache (small)  │     │ Realtime (leaderboard, queue) │
└──────────────────────┘     └──────────────────────────────┘
```
- **One app, three roles.** After login, `profiles.role` decides the shell: `mentor`, `student`, or `parent` (read-only).
- **Thin client, smart database.** The client displays and collects input. Postgres functions decide XP, streaks, and scores.
- **Server time is the truth.** Day boundaries use the student's timezone (`Africa/Addis_Ababa`).

## 2. Stack
| Area | Choice | Notes |
|---|---|---|
| UI | Flutter (stable), Material 3 | Android only, `minSdk 24`, `compileSdk 37` |
| State | `flutter_riverpod` | AsyncNotifier / providers per feature (auto-retry disabled) |
| Routing | `go_router` | role-based redirect + adaptive `NavigationRail` (>= 600 dp) |
| Backend | `supabase_flutter` | Auth, DB, Private Storage, `SECURITY DEFINER` RPCs, Edge Functions |
| Images | `image_picker`, `flutter_image_compress`, `crypto` | compress <=1600 px JPEG, strip EXIF, SHA-256 hash |
| Notifications | `flutter_local_notifications`, `timezone` | study reminders + streak-at-risk (quiet hours 21:30–06:30) |
| Animation | `flutter_animate`, `confetti` | XP count-up, level-up, finite flame pulse, reduce-motion aware |
| Fonts | Bundled `assets/fonts/` (`Nunito.ttf`, `Baloo2.ttf`) | offline-first; `Nunito` is the active UI font (`DESIGN.md`) |
| Storage (local) | `shared_preferences`, `path_provider` | startup cache, theme/sound prefs, offline upload queue, Parent PIN |
| Haptics | `HapticFeedback` (built in) | via `AppFeedback` |
Verify the latest stable versions on pub.dev before adding. Pin versions in `pubspec.yaml`.

## 3. Folder structure
```
final_boss/
├─ docs/
│  ├─ AGENT.md  ARCHITECTURE.md  DATABASE.md  DESIGN.md  GAMIFICATION.md
│  └─ MASTER_PROMPT.md  PLAN.md  RELEASE.md  SECURITY.md  STATE.md
├─ assets/
│  └─ fonts/                   # Baloo2.ttf, Nunito.ttf
├─ lib/
│  ├─ main.dart
│  ├─ app.dart                 # MaterialApp.router, theme, Game Lock trigger
│  ├─ core/
│  │  ├─ config/env.dart       # reads --dart-define
│  │  ├─ demo/demo_store.dart  # interactive offline preview when Env is unconfigured
│  │  ├─ notifications/        # NotificationPlanner, LocalStudyNotificationService
│  │  ├─ supabase/client.dart
│  │  ├─ router/app_router.dart
│  │  ├─ theme/                # AppPalette presets, AppTheme, AppTextStyles, ThemeProvider
│  │  ├─ strings.dart
│  │  └─ utils/                # AppFeedback, DateHelpers, Result, AppStartupCache
│  ├─ shared/widgets/          # GameCard, XpBar, StreakFlame, RivalryCard, QuestScoreCard,
│  │                           # WeeklyPrizeCard, WeeklyGoalCard, XpHistoryCard, AppIconBadge,
│  │                           # ResponsiveCenter/AdaptiveNavShell, SkeletonBox, Empty/ErrorState
│  └─ features/
│     ├─ auth/                 # login, 2-page multi-role register, session, role & avatar providers
│     ├─ parent/               # read-only parent progress dashboard, student link recovery & switch, theme sheet
│     ├─ home/                 # student executive summary + featured carousel
│     ├─ plan/                 # study blocks, weekly view, 4-week repeat
│     ├─ checkin/              # monotonic Stopwatch timer, 80% rule, RewardPopup
│     ├─ submissions/          # camera/gallery upload, work source, offline queue, history
│     ├─ arena/                # weekly & all-time leaderboard, rivalry battle bar, prize card
│     ├─ quests/               # daily quests, mystery chest
│     ├─ profile/              # Quest Score, badges, XP history, theme/sound, Study Lock link
│     ├─ practice/             # MCQ practice mode backed by mentor question bank
│     ├─ subjects/             # subject models, repository, picker
│     ├─ game_lock/            # Kotlin MethodChannel bridge, overlay gate, parent setup
│     └─ mentor/               # dashboard, review queue, students, detail, mock tests, questions, settings
├─ supabase/
│  ├─ migrations/              # 0001_init.sql .. 0026_cross_role_polish_and_avatars.sql
│  ├─ functions/               # Edge Functions (create-student, manage-student)
│  └─ tests/                   # SQL RLS & RPC test scripts
├─ android/                    # Kotlin Study Lock service, Device Admin, R8 release config
└─ test/
```

## 4. Layers inside a feature
`data` (Supabase calls, DTOs) → `domain` (models) → `presentation` (providers + widgets).
Keep Supabase calls inside `data/` repositories. Widgets never call Supabase directly.

Cross-role state consistency:
- User-facing data providers (`studentDetailProvider`, `studentMockTestsProvider`, `parentOverviewProvider`, etc.) watch `authControllerProvider.select((s) => (s.profile?.id, ...))` so account switches invalidate cached state cleanly.
- Cross-role mutations (mentor review, student create/delete, mentor settings/prize/double-XP, avatar updates, parent re-linking) explicitly invalidate sibling role providers (`homeControllerProvider`, `mentorDashboardProvider`, `mentorStudentsProvider`, `parentOverviewProvider`, `arenaLeaderboardProvider`).
- `UserAvatar` (`lib/shared/widgets/user_avatar.dart`) resolves 60-second signed URLs lazily inside `_SignedAvatarImage` with clean initial fallback when offline or unconfigured.

## 5. Responsibilities
| Thing | Client | Database |
|---|---|---|
| Show schedule, create blocks | ✔ (insert via RLS) | validates |
| Start / finish check-in | calls RPC | validates time window + duration, awards XP |
| Streak, freezes, conversion XP | displays | `sync_streak` function |
| Submission upload | compresses, uploads to Storage, calls `submit_work` | stores row |
| Approve/reject | mentor UI calls `review_submission` | awards XP, updates quests |
| Leaderboard | displays | `get_leaderboard` |
| Quest Score | displays | `get_quest_score` |
| Account creation & management | mentor UI → Edge Functions `create-student` / `manage-student` | uses service role on server only |
| Practice MCQs | displays questions, submits chosen index | `get_practice_questions`, `submit_question_attempt` |
| Study Lock sync | native watcher + parent PIN + local midnight state | `get_game_lock_settings`, `sync_game_lock_settings`, fallback code RPCs |

## 6. Data flow example (check-in)
1. Student taps **Start** on a block → `rpc('start_check_in', block_id)`.
2. Server checks: block belongs to student, today (local), inside time window → creates `check_ins` row with server `started_at`.
3. Student taps **Done** → `rpc('complete_check_in', block_id)`.
4. Server checks elapsed time ≥ 80% of planned duration → awards XP, calls `sync_streak`, updates quests.
5. Function returns a summary (`xp_gained`, `streak`, `level_up`, `quests_completed`). UI plays the reward animation.

## 7. Error and offline handling
- Wrap calls in a `Result`-style type. Map errors to friendly messages.
- No internet: show cached Home summary with an "offline" banner; disable actions that need the server (check-in, upload). Queue photo uploads locally and retry (Phase 3).
- Never fake XP locally.

## 8. Config and environments
- `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`
- Two Supabase projects if possible: `dev` and `prod`. Default to dev.
- `.env.example` documents variables. Real values never committed.

## 9. Build and distribution
- Sideloaded APK (no Play Store needed). Signed release build with a keystore stored outside the repo.
- Release flags: R8 minify on, `android:allowBackup="false"`, no cleartext traffic.

## 10. Testing
- Unit tests for date helpers and mappers.
- SQL tests (`supabase/tests/`) for: streak logic, freeze usage, conversion XP, XP dedupe, RLS isolation (student A cannot read student B's submissions), check-in window and duration rules.
- Widget tests for XpBar, StreakFlame, role redirect.

## 11. Phase 4 implemented: game lock (Android native)
Kotlin module in `android/app/src/main/kotlin/com/finalboss/app/` exposed through `MethodChannel('com.finalboss.app/game_lock')`:
- `AppBlockerAccessibilityService` (`canRetrieveWindowContent="false"`) listens only to `TYPE_WINDOW_STATE_CHANGED` for the foreground package name and shows a persistent notification while active.
- `GameLockOverlayScreen` (`/student/game-lock`) shows the daily Grade 11 MCQ (or accepts a mentor 24-hour fallback code) when a blocked package opens and today's unlock is not active.
- `GameLockStore` persists blocked packages, local "unlocked until midnight" timestamp, and block counts, synced with Supabase (`game_lock_settings`).
- `FinalBossDeviceAdminReceiver` (configured in `GameLockSetupScreen` with a parent present and a local salted SHA-256 `ParentPinStore`) prevents accidental uninstallation.
- `GameLockSetupScreen` includes battery optimization exemption shortcuts and Tecno/Infinix/Itel Phone Master autostart guidance.
See `SECURITY.md` section 9 for privacy rules.
