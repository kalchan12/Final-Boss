# STATE.md — Living project state

**The agent must update this file at the end of every task.** Keep it short and current. Read it first in every session.

## Current status
- **Phase:** 0 (scaffold) — complete (awaiting owner migration review & "start Phase 1")
- **Last updated by:** Lead Engineer Agent / 2026-12-08
- **Next action:** Owner reviews and applies `supabase/migrations/0001_init.sql`, then says `"start Phase 1"`

## Project summary
Final Boss: Android app (Flutter + Supabase) that turns studying into a competitive game for two 11th graders and their mentor. Server-side XP/streaks/score. See `PLAN.md`.

## Environment
- Flutter version: `Flutter 3.47.7` (stable) / `Dart 3.13.5`
- Supabase project: (dev project ref — not yet linked; no keys here)
- Test devices: (pending Android device/emulator test)
- How to run: `flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`
- How to apply migrations:
  1. Open your Supabase project dashboard -> **SQL Editor** -> **New query**.
  2. Copy and paste the contents of `supabase/migrations/0001_init.sql` and click **Run**.
  3. (Alternative with Supabase CLI): run `supabase link --project-ref <your-dev-ref>` then `supabase db push`.
  4. In Supabase Dashboard -> **Authentication** -> **Providers** -> **Email**, turn **OFF** "Allow new users to sign up" (public sign-ups must stay disabled per `SECURITY.md`).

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

## In progress
- (none)

## Next up (from PLAN.md)
1. Owner reviews/applies `supabase/migrations/0001_init.sql` and confirms open questions
2. Phase 1, Task 1: Auth (login screen, session handling, real role redirect from `profiles.role`)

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

## Open questions (agent: add here instead of guessing)
- [x] App display name -> **Final Boss**
- [ ] Confirm Android package ID `com.finalboss.app` (changed from `com.studyquest.app` to match Final Boss)
- [ ] Can we delete the original `studyquest-agent-pack.zip` file from the repo root?
- [ ] Prize for the weekly winner (owner decides)
- [ ] Subjects list for the two students
- [ ] Exact exam date
- [ ] Weekly submission target per student (default 3)

## Known issues
- Not yet run on a physical Android phone or emulator in this session (smoke-tested via `flutter test` only).
- `flutter_local_notifications` and `image_picker` were added to `pubspec.yaml` per `ARCHITECTURE.md`; their Android permissions (`CAMERA`, `POST_NOTIFICATIONS`) are listed in `SECURITY.md`, and `flutter_local_notifications` may also merge `RECEIVE_BOOT_COMPLETED`/`VIBRATE` during Android builds.

## Ideas (not approved yet)
- (empty)

## Security log
- 2026-12-08: Created `0001_init.sql` with RLS enabled on every table, private `submissions` bucket (5 MB, JPEG/PNG), and `image_hash` deduplication. No secrets committed.
