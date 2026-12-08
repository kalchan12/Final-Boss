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
- **One app, two roles.** After login, `profiles.role` decides the shell: `mentor` or `student`.
- **Thin client, smart database.** The client displays and collects input. Postgres functions decide XP, streaks, and scores.
- **Server time is the truth.** Day boundaries use the student's timezone (`Africa/Addis_Ababa`).

## 2. Stack
| Area | Choice | Notes |
|---|---|---|
| UI | Flutter (stable), Material 3 | Android only, minSdk 24 |
| State | `flutter_riverpod` | AsyncNotifier / providers per feature |
| Routing | `go_router` | role-based redirect |
| Backend | `supabase_flutter` | Auth, DB, Storage, Realtime |
| Images | `image_picker`, `flutter_image_compress` | compress + strip EXIF before upload |
| Notifications | `flutter_local_notifications` | study reminders; FCM only if needed later |
| Animation | `flutter_animate`, `confetti`, optional `lottie` | XP count-up, level-up, flame |
| Fonts | `google_fonts` **or** bundled font assets | prefer bundled (unreliable internet) |
| Storage (local) | `shared_preferences` or `hive` | cache last home summary for fast start |
| Haptics | `HapticFeedback` (built in) | |
Verify the latest stable versions on pub.dev before adding. Pin versions in `pubspec.yaml`.

## 3. Folder structure
```
final_boss/
├─ docs/
│  ├─ AGENT.md  ARCHITECTURE.md  DATABASE.md  DESIGN.md  GAMIFICATION.md
│  └─ MASTER_PROMPT.md  PLAN.md  SECURITY.md  STATE.md
├─ assets/
│  └─ fonts/                   # Baloo2.ttf, Nunito.ttf
├─ lib/
│  ├─ main.dart
│  ├─ app.dart                 # MaterialApp.router, theme
│  ├─ core/
│  │  ├─ config/env.dart       # reads --dart-define
│  │  ├─ supabase/client.dart
│  │  ├─ router/app_router.dart
│  │  ├─ theme/                # tokens, theme, text styles
│  │  ├─ strings.dart
│  │  └─ utils/                # date helpers, formatters, result/error types
│  ├─ shared/widgets/          # XpBar, StreakFlame, GameCard, BigButton, EmptyState
│  └─ features/
│     ├─ auth/                 # login, session, role provider
│     ├─ home/                 # student HUD
│     ├─ plan/                 # study blocks, weekly view
│     ├─ checkin/              # start/finish study session
│     ├─ submissions/          # camera/gallery upload, history
│     ├─ arena/                # leaderboard, rivalry card
│     ├─ quests/               # daily quests, chest
│     ├─ profile/              # stats, badges, Quest Score
│     └─ mentor/               # dashboard, review queue, student detail, mock tests, prizes
├─ supabase/
│  ├─ migrations/              # 0001_init.sql, 0002_...
│  ├─ functions/               # Edge Functions (create-student)
│  └─ tests/                   # SQL test scripts
├─ android/                    # + native module in Phase 4
└─ test/
```

## 4. Layers inside a feature
`data` (Supabase calls, DTOs) → `domain` (models) → `presentation` (providers + widgets).
Keep Supabase calls inside `data/` repositories. Widgets never call Supabase directly.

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
| Account creation | mentor UI → Edge Function `create-student` | uses service role on server only |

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

## 11. Phase 4 preview: game lock (Android native)
Kotlin module exposed through a Flutter `MethodChannel`:
- `ForegroundWatcherService` (foreground service) reads the foreground package name only.
- `LockOverlayActivity` shows the daily question screen when a blocked package opens and today's question is unsolved.
- Blocked package list and "unlocked until" timestamp are stored locally and synced from Supabase.
- `DeviceAdminReceiver` (set up with a parent present) prevents uninstalling.
- Needs: Usage Access, Display over other apps, Accessibility (read package name only), battery optimization exemption, autostart on Tecno/Infinix/Itel.
See `SECURITY.md` section 8 for privacy rules. Do not start before Phases 1-3 are stable.
