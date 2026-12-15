# Final Boss

**Final Boss** (`com.finalboss.app`) is an Android-only competitive study tracker built with **Flutter** and **Supabase** for two 11th-grade students and their mentor. It turns daily studying into an honest, game-like loop—XP, levels, streaks, daily quests, proof-of-work photo reviews, and a head-to-head Arena—while keeping **all XP, streak, and Quest Score rules strictly in Postgres**.

---

## Features

### Student, Mentor & Parent Registration
- **2-Page Registration (`RegisterScreen`):** Choose **Student**, **Mentor** (protected by a server-side `mentor_invite_codes` hash), or **Parent** (linked to a student's Arena nickname) on Page 1, then add an optional EXIF-stripped profile photo (stored in private `avatars` bucket), nickname, and account link on Page 2.
- **Parent View (`ParentHomeScreen`):** Read-only student progress screen showing the linked student's avatar, mentor attribution, Quest Score, XP/level, streak, today's study blocks, weekly submission goal, 14-day adherence heatmap, and mock test trend—plus unlinked nickname recovery, Switch Student modal, and theme selector sheet.

### Student Shell
- **Login:** Clean email/password login with offline preview buttons when Supabase keys are omitted.
- **Home Executive Summary:** 4-card overview featuring a featured carousel (Weekly Prize / Final Sprint / Double XP), a compact HUD summary card (level, XP progress bar, streak & freeze count, exam countdown), today's scheduled study blocks, and a consolidated Daily Quests + Mystery Chest + Weekly Submission Goal card.
- **Study Plan (`Plan`):** Self-arranged Mon–Sun weekly study blocks with subject color accents, optional 4-week repeat (`series_id`), read-only past days, and mutation locks once a block's check-in starts.
- **Focus Study Session:** Monotonic `Stopwatch` countdown synced against server timestamps; completion requires at least 80% of planned duration (verified on the server) and records actual studied seconds before showing `RewardPopup`.
- **Proof-of-Work Uploads:** Camera/gallery capture compressed to max 1600 px JPEG (quality 85, EXIF stripped, SHA-256 deduplicated), tagged by source (`School Worksheet`, `Mentor Worksheet`, `Student Question`), with an offline upload queue and automatic retry.
- **Arena:** Weekly (Mon–Sun in `Africa/Addis_Ababa`) and All-Time leaderboards showing nicknames and avatars only, head-to-head rivalry battle bar, and the mentor's weekly cash/ETB prize pot.
- **Practice Mode:** Mentor-written multiple-choice questions that award XP on a student's first correct answer.
- **Profile & Customization:** Editable profile avatar (camera/gallery/remove), Quest Score (`0–100`: 50% Effort + 50% Exam Readiness) with improvement tips, trophy badges, collapsible XP history, sound toggle, 3 Gen-Z theme presets (**Navy Dark**, **Clean Light**, **Pinkish**), and parent-supervised **Study Lock** setup.
- **Android Study Lock (Parent-Supervised):** Optional native Kotlin foreground-package watcher (`AppBlockerAccessibilityService`) with Device Admin uninstall protection, local hashed Parent PIN, daily MCQ unlock, and 24-hour mentor fallback codes.

### Mentor Shell
- **Dashboard:** Per-student overview showing Quest Score, active streak, weekly XP, last active day, and pending review indicators.
- **Review Queue:** Pinch-to-zoom worksheet viewer with 60-second private signed URLs, work-source badge (`School`, `Mentor`, `Question`), approve/reject controls, 0–30 bonus XP, and feedback.
- **Students & Subjects:** Create student accounts securely via Edge Function (`create-student`), manage subjects (including 6 one-tap starter subjects), search students, and inspect Student Detail (14-day adherence heatmap, mock test trend chart, weekly submission target, final exam score lock, password reset, and cascade account deletion via `manage-student`).
- **Settings & Question Bank:** Configure weekly prizes & ETB reward amounts, toggle Double-XP windows, manage the MCQ Question Bank, and switch app themes.

- **Interactive Offline Demo Mode:** When launched without `--dart-define` Supabase keys, Final Boss starts in an in-memory preview (`DemoStore`) with one-tap **Student** (`student@finalboss.demo`), **Mentor** (`mentor@finalboss.demo`), and **Parent** (`parent@finalboss.demo`) buttons on the login screen (plus demo mentor invite code `MENTOR-DEMO` on registration).

---

## Tech Stack

| Layer | Technology |
|---|---|
| Mobile UI | Flutter (Material 3), Android only (`minSdk 24`, `compileSdk 37`) |
| State & Routing | `flutter_riverpod`, `go_router` (role-based shells + adaptive `NavigationRail` >= 600 dp) |
| Backend | Supabase (Auth, Postgres, RLS, `SECURITY DEFINER` RPCs, Private Storage, Edge Functions) |
| Media & Storage | `image_picker`, `flutter_image_compress`, `crypto` (SHA-256), `shared_preferences`, `path_provider` |
| Notifications & Motion | `flutter_local_notifications`, `timezone`, `flutter_animate`, `confetti` |
| Native Android Lock | Kotlin `AccessibilityService`, `DeviceAdminReceiver`, `MethodChannel` (`com.finalboss.app/game_lock`) |

---

## Project Structure

```text
final_boss/
├─ android/app/src/main/kotlin/com/finalboss/app/   # Native Android Study Lock & MethodChannel
├─ assets/fonts/                                    # Bundled Nunito.ttf and Baloo2.ttf
├─ docs/                                            # Architecture, DB, Gamification, Security, Design & Release docs
├─ lib/
│  ├─ main.dart / app.dart                          # Startup cache preload, Supabase init, MaterialApp.router
│  ├─ core/                                         # config, demo store, notifications, router, theme, strings, utils
│  ├─ shared/widgets/                               # GameCard, UserAvatar, XpBar, StreakFlame, RivalryCard, etc.
│  └─ features/                                     # auth, home, plan, checkin, submissions, arena, quests,
│                                                   # profile, practice, subjects, game_lock, mentor
├─ supabase/
│  ├─ migrations/                                   # 0001_init.sql .. 0026_cross_role_polish_and_avatars.sql
│  ├─ functions/                                    # create-student, manage-student Edge Functions
│  └─ tests/                                        # SQL RLS & RPC verification scripts
└─ test/                                            # Unit, widget, layout, theme, and privacy tests
```

---

## Getting Started

### Prerequisites
- Flutter SDK `3.47.7+` / Dart `3.13.5+`
- Android SDK (`minSdk 24`, JDK 17)
- A Supabase project (optional for Demo Mode; required for production use)

### 1. Run in Offline Demo Mode
```bash
flutter pub get
flutter run
```
Tap **Demo Student** or **Demo Mentor** on the login screen to explore the app with seeded local data.

### 2. Run Connected to Supabase
Copy the variable names from [`.env.example`](.env.example) and pass them via `--dart-define` (never commit real keys):

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_OR_PUBLISHABLE_KEY
```

### 3. Supabase Backend Setup
1. Apply every migration in `supabase/migrations/` in strict numerical order (`0001_init.sql` through `0026_cross_role_polish_and_avatars.sql`) via the Supabase SQL Editor or `supabase db push`.
2. Deploy the Edge Functions in `supabase/functions/`:
   - `create-student`
   - `manage-student`
3. Seed at least one invite code hash in `public.mentor_invite_codes` (see [docs/RELEASE.md](docs/RELEASE.md)) so a mentor can register (or seed a mentor profile in Auth + `profiles`). Students and parents can register directly from the app (`RegisterScreen`).
4. Run the SQL verification scripts in `supabase/tests/` (`0001` through `0006`) to verify RLS isolation and RPG rules (each script wraps itself in a rolled-back transaction).

---

## Testing & Quality Checks

```bash
flutter analyze
flutter test
```

---

## Release Build & Deployment

See [docs/RELEASE.md](docs/RELEASE.md) for:
- One-time release keystore generation and **two-copy backup instructions**
- Building the R8-minified, signed Android APK (`flutter build apk --release`)
- Low-end device profiling (`flutter run --profile`)
- Parent instructions for deactivating Device Admin protection before uninstalling

---

## Security & Privacy Highlights

- **Server-side truth:** Clients cannot write to `xp_ledger`, `streaks`, `daily_quests`, `student_badges`, or `check_ins` directly; all mutations run through `SECURITY DEFINER` Postgres RPCs using server `now()` and student timezones (`Africa/Addis_Ababa`).
- **Least-privilege secrets:** Only `SUPABASE_URL` and the anon/publishable key are compiled into the client; `SUPABASE_SERVICE_ROLE_KEY` lives strictly inside Supabase Edge Function secrets.
- **Minor privacy:** The Arena shows nicknames and avatars only, worksheet photos live in a private 5 MB bucket served via 60-second signed URLs with EXIF metadata stripped, and **zero** third-party ads, analytics, or tracking SDKs are included.
- **Minimal Study Lock:** `AppBlockerAccessibilityService` sets `canRetrieveWindowContent="false"` and inspects only the foreground package name (`TYPE_WINDOW_STATE_CHANGED`).

Full details are documented in [docs/SECURITY.md](docs/SECURITY.md).

---

## Documentation

| Document | Purpose |
|---|---|
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | App layers, stack, folder layout, data flows, and native Study Lock module |
| [docs/DATABASE.md](docs/DATABASE.md) | Postgres schema, RLS policies, RPC functions, Storage bucket, and Edge Functions |
| [docs/GAMIFICATION.md](docs/GAMIFICATION.md) | XP economy, streaks & freezes, levels, daily quests, Quest Score, and healthy limits |
| [docs/DESIGN.md](docs/DESIGN.md) | Visual principles, 3 Gen-Z theme palettes, typography, spacing, and shared components |
| [docs/SECURITY.md](docs/SECURITY.md) | Threat model, RLS/anti-cheat invariants, EXIF stripping, and Study Lock privacy rules |
| [docs/RELEASE.md](docs/RELEASE.md) | Keystore setup, release APK build, Supabase rollout checklist, and Device Admin removal |
| [docs/PLAN.md](docs/PLAN.md) | Phased implementation roadmap and future backlog |
| [docs/STATE.md](docs/STATE.md) | Living project state, migration checklist, decisions log, and security log |
| [docs/AGENT.md](docs/AGENT.md) | Engineering rules and definition of done for coding sessions |
