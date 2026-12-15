# PLAN.md

Work in order. Finish a phase completely (all acceptance checks) before starting the next one. The owner says "start Phase N" to begin each phase.

## Scope for version 1
- Users: **two 11th-grade students** and **one mentor**. Android only.
- NOT in version 1: 4th/7th graders, parent view, iOS, web, Play Store release, push notifications from server.

---

## Phase 0 — Scaffold
- [x] Flutter project, Android only, minSdk 24, package `com.finalboss.app`
- [x] Dependencies, folder structure (see `ARCHITECTURE.md`)
- [x] Theme tokens and base widgets (`DESIGN.md`)
- [x] Router with student and mentor shells (placeholders)
- [x] Supabase init via `--dart-define`; `.env.example`; `.gitignore`
- [x] `supabase/migrations/0001_init.sql` (tables, RLS enabled, helpers, `game_config` seed)
- [x] `flutter analyze` clean, smoke test passes
- [x] `STATE.md` updated

**Done when:** app launches to a login placeholder, analyze is clean, migration file reviewed by the owner.

## Phase 1 — Core loop (MVP)
1. [x] Auth: login screen, session handling, role redirect
2. [x] Edge Function `create-student`; mentor "Add student" screen
3. [x] Subjects (mentor creates; students pick)
4. [x] Plan: create/edit/delete study blocks, weekly repeat (4 weeks), week view
5. [x] RPCs: `start_check_in`, `complete_check_in`, `award_xp`, `sync_streak`, `level_for_xp`
6. [x] Study session screen (timer, 80% rule) + `RewardPopup`
7. [x] Streaks with freezes and conversion XP (see `GAMIFICATION.md`)
8. [x] Home HUD: level, XP bar, streak, today's blocks (cache first)
9. [x] Submissions: compress, strip EXIF, upload to private bucket, `submit_work`
10. [x] Mentor review queue: view image, approve/reject, bonus XP, feedback; `review_submission`
11. [x] Arena: `get_leaderboard` (week + all-time), rivalry card
12. [x] Mentor dashboard: per-student overview via `get_mentor_overview`
13. [x] SQL tests for streaks, freezes, conversion, dedupe, RLS isolation, check-in rules

**Done when:** both students and the mentor can complete a full day on real phones: plan → study → check in → upload → mentor approves → XP and leaderboard update, with no client-side XP logic.

## Phase 2 — Make it addictive (the good kind)
1. [x] Quest Score (`get_quest_score`) with Effort and Readiness parts + tip line
2. [x] Exam countdown + "Final Sprint" mode
3. [x] Mock tests (mentor enters score) + boss bonus XP
4. [x] Daily quests (3) + mystery chest
5. [x] Levels and titles; level-up celebration
6. [x] Badges (small starter set)
7. [x] Weekly prizes table + mentor prize setting + winner banner
8. [x] Double-XP window (mentor toggle)
9. [x] Local notifications: study reminders per block, streak-at-risk reminder (quiet hours 21:30-06:30, max 2 per day)
10. [x] Mentor student-detail: adherence heatmap, XP history, mock chart

**Done when:** students can see how to raise their Quest Score, quests and chest work, and notifications respect quiet hours.

## Phase 3 — Polish and reliability
1. [x] Animations, haptics, optional sounds, reduce-motion support
2. [x] Offline handling: cached Home, queued photo uploads with retry
3. [x] Skeleton loaders, empty/error states everywhere
4. [x] Mentor-written question bank (MCQ) + practice mode that gives XP (tables from `DATABASE.md` section 3)
5. [x] Performance check on a low-end Android phone (code/memory audit + `360x640` overflow fixes verified; run `flutter run --profile` on target device before distribution)
6. [x] Signed release APK, keystore backup instructions

## Phase 4 — Game lock (Android native, one student, with parent present)
1. [x] Kotlin foreground-watcher service + MethodChannel
2. [x] Lock overlay with the daily question (answer validated in app; fallback code from mentor)
3. [x] Local "unlocked until midnight" state + sync with Supabase
4. [x] Device admin for uninstall protection; parent PIN
5. [x] Battery-optimization exemption and autostart guide for Tecno/Infinix/Itel
6. [x] Privacy review against `SECURITY.md` section 9

## Phase 5 — State, lifecycle & bug fixes
1. [x] Sign-out cache hygiene (preserve theme & sound prefs) + disable Riverpod silent retry across screen providers
2. [x] Account-scoped provider invalidation + upload queue flush concurrency lock
3. [x] StudySession resume timer sync, MysteryChest double-tap guard, cross-tab XP/badge refresh, and auth-ready game-lock check

## Phase 6 — Responsive phone, foldable & tablet layouts
1. [x] Adaptive NavigationRail (>= 600dp) & max-width content framing across Student and Mentor shells
2. [x] Multi-column tablet views (Home HUD, Profile, Arena, Mentor Dashboard, Mentor Review side-by-side) + tablet viewport tests

## Phase 7 — Nice-to-have student & mentor features
1. [x] Student XP History card on Profile & Weekly Submission Goal tracker (plus code-only SQL `0019`)
2. [x] Offline upload queue Home shortcut, Mentor Students search, Mentor Question Bank subject filter, and router fallback page

## Phase 8 — Security controls, theme audit & mentor management
1. [x] Complete `AppPalette` migration across all features (`Navy Dark`, `Clean Light`, `Pinkish`)
2. [x] Cross-tab state sync, `DemoStore` rule alignment, and `XpHistoryCard` label formatting
3. [x] Edge Function `manage-student` (password reset & cascade deletion), final exam score lock, and weekly prize status (`0020`)
4. [x] Study session leave guard, plan delete confirm, and pull-to-refresh flows

## Phase 9 — Premium UI & card craft polish
1. [x] Redesigned `GameCard` accents (`topGlow`, `leftBar`, `halo`) and shared primitives (`AppIconBadge`, `StatusPill`, `SectionHeader`)
2. [x] Upgraded gamification, badge, theme-preview, and chart cards across Student & Mentor screens

## Phase 10 — Weekly cash prize & fast cold start
1. [x] Weekly ETB cash pot (`0021_weekly_prize_money.sql`) + shared `WeeklyPrizeCard` on Home and Arena
2. [x] Cache-first startup (`AppStartupCache`), parallel prefs preload, and lazy Game Lock loading
3. [x] Post-Phase 10 polish: Profile remake, enlarged Arena stage, Final Boss branding, submission `WorkSource` sync (`0022`), check-in `actual_seconds` & block mutation guards (`0023`), and 4-card Home executive summary

## Later (do not build now)
- Parent view (read-only progress)
- 4th and 7th grade accounts
- Server push (FCM)
- Amharic / Afaan Oromo UI
- Web dashboard for the mentor
- Team challenges

## Ideas parking lot
Agents: add ideas to `STATE.md` under "Ideas". Do not implement them without owner approval.
