# AGENT.md — Rules for the coding agent

Read this file at the start of every session. It tells you how to work on Final Boss.

## 1. Mission
Build an Android app (Flutter + Supabase) that makes two 11th graders want to study every day, and gives their mentor clear visibility. Competitive, game-like, honest, secure.

## 2. Read order
1. `AGENT.md` (this file)
2. `STATE.md` (where we are right now)
3. `PLAN.md` (what to build and in which order)
4. `SECURITY.md`, `DATABASE.md`, `GAMIFICATION.md`, `ARCHITECTURE.md`, `DESIGN.md` (read what the current task needs)

If files disagree: SECURITY > DATABASE > GAMIFICATION > ARCHITECTURE > DESIGN > PLAN. If you find a conflict, write it in `STATE.md` under "Open questions".

## 3. How to work
- One task at a time, from `PLAN.md`, in order. Do not jump ahead.
- Start each task with a plan of 3-7 lines. Then implement.
- Keep changes small. One logical change per commit (`feat:`, `fix:`, `chore:`, `docs:`).
- Do not add features that are not in `PLAN.md`. Suggest them in `STATE.md` under "Ideas" instead.
- Do not refactor unrelated code.
- Do not invent packages, APIs, or SQL features. If unsure, check official docs (pub.dev, supabase.com/docs, dart.dev, flutter.dev) and say what you verified.
- If a task is blocked or unclear, stop and ask. Do not guess on security, data model, or scoring rules.

## 4. Non-negotiable rules
1. **XP, streaks, Quest Score are computed in Postgres, never in Flutter.** The client only calls RPC functions and reads results.
2. **Never trust the device clock.** Use server time and the student's timezone (`Africa/Addis_Ababa`).
3. **RLS is enabled on every table.** Never disable RLS to "make it work". Fix the policy.
4. **No secrets in code, logs, commits, or chat.** Only `SUPABASE_URL` and the anon key go into the app (via `--dart-define`).
5. **No `service_role` key in the client.** Ever.
6. **No third-party analytics, ads, or tracking SDKs.** These users are minors.
7. Ask before adding any package that needs a new Android permission.

## 5. Code conventions
- Dart: follow `flutter_lints`. Null-safe. Prefer `final`. No `dynamic` unless unavoidable.
- Feature-first folders (see `ARCHITECTURE.md`). A feature owns its screens, providers, and models.
- UI strings live in `lib/core/strings.dart` (easy to translate later).
- Colors, spacing, text styles come from the theme tokens in `DESIGN.md`. No hardcoded hex values in widgets.
- Every network call: handle loading, empty, error, and offline states. Show friendly messages, not stack traces.
- Models: immutable classes with `fromJson` / `toJson`.
- Name SQL objects in `snake_case`. Every migration is a new numbered file. Never edit an applied migration.

## 6. Definition of done (for every task)
- [ ] Works on a real Android device or emulator
- [ ] `flutter analyze` has no errors or warnings
- [ ] Tests added or updated for logic you touched (SQL functions: add a test script in `supabase/tests/`)
- [ ] RLS checked for any new table or function
- [ ] `STATE.md` updated (done, next, decisions, open questions)
- [ ] You wrote a short plain-English summary for the owner

## 7. Communication style
The owner is not a native English speaker and sometimes uses voice dictation. Use short sentences. Define technical words once. Give a clear "what I did / what is next / what I need from you" at the end of each task.

## 8. Things you must never do
- Do not run destructive commands (drop tables, `rm -rf`, force push) without explicit approval.
- Do not apply migrations to the production Supabase project yourself. Provide the SQL and instructions.
- Do not implement the game-lock (Kotlin) feature before Phase 4.
- Do not put XP rules in the UI "temporarily".
