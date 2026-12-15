# SECURITY.md

This app stores data about **minors** (students) and their schoolwork photos. Security and privacy rules here have the highest priority over every other file.

## 1. Threats we care about
| Threat | Example | Defense |
|---|---|---|
| Cheating | Student edits XP, changes phone clock, taps "Done" instantly | XP only in DB functions, server time, minimum duration, mentor approval for uploads |
| Data leak | One student sees another's photos or details | RLS on all tables, private storage, signed URLs |
| Key leak | Keys pushed to GitHub or pasted in chat | No secrets in code, `.gitignore`, only anon key in client |
| Account abuse | Random people register as mentors | Mentor registration requires a server-side invite code hash in `mentor_invite_codes`; parents get read-only linked-student access only |
| Privacy of minors | Real names, locations, tracking | Nicknames on leaderboard, no analytics/ads SDKs, EXIF stripped |
| Spam/DoS | Mass uploads or RPC calls | Rate limits in RPC functions, storage size limits |
| Device tampering | Rooted phone, uninstalling the blocker | Accept risk for XP (server-side checks); device admin for blocker |

## 2. Authentication
- Supabase Auth, email + password.
- Multi-role self-registration (`RegisterScreen`, 2 pages) supports `student`, `mentor`, and `parent` via `supabase.auth.signUp` + `complete_user_registration` (`0025`):
  - **Student:** linked to a selected or default `mentor_id`.
  - **Mentor:** requires an active server-side invite code hash in `mentor_invite_codes` (RLS deny-all for clients).
  - **Parent:** linked to an existing student by Arena `@nickname` (`linked_student_id`), granting read-only progress access via `get_parent_overview()`.
- Mentors can also create student accounts directly through `create-student`, and reset passwords or delete student accounts + storage via `manage-student`.
- Minimum password length 8. Let the mentor reset a student's password.
- Keep sessions with Supabase's secure storage. Sign out clears local cache.
- The role is read from `profiles.role` on the server side (RLS). Never trust a role stored only on the device.

## 3. Authorization (RLS)
- RLS enabled on **every** table, deny by default.
- Student: own rows only. Mentor: rows of own students only (`is_mentor_of`).
- Clients have **no write access** to `xp_ledger`, `streaks`, `daily_quests`, `student_badges`.
- All `SECURITY DEFINER` functions: `set search_path = public`, check `auth.uid()` first, validate every argument, and never accept a student id from a student caller (use `auth.uid()`).
- Revoke execute on internal functions (`award_xp`, `sync_streak` internals) from `anon` and `authenticated`; grant only to the public-facing RPCs.
- Required tests (in `supabase/tests/`): student A cannot read B's submissions or ledger; student cannot insert XP; student cannot approve own submission; mentor cannot see another mentor's students.

## 4. Anti-cheat rules (server side)
- Server time only (`now()`), student timezone from `profiles.timezone`.
- Check-in window: start −10 min to end +30 min of the planned block, on the planned local date.
- Finish requires elapsed ≥ 80% of planned duration (measured between server timestamps).
- Max 3 XP-bearing blocks per day, 100 auto-XP per day.
- Blocks may be created only for today or future dates; editing past blocks is blocked, and `guard_checked_in_study_block` prevents editing or deleting a block once check-in has started.
- `xp_ledger` has `unique (student_id, dedupe_key)` so nothing is awarded twice.
- Submissions give XP only after mentor approval. The same image should not be rewarded twice: store a hash (`sha256` of the compressed file) in `submissions` (add column `image_hash`) and reject duplicates per student.

## 5. Storage and photos
- Private bucket `submissions`, 5 MB max, `image/jpeg` and `image/png` only.
- Object path `{student_id}/{uuid}.jpg`; policies check the first folder equals `auth.uid()` (student) or belongs to the mentor's student (mentor).
- Client compresses to max 1600 px, quality 85, **EXIF removed** (GPS location must not be uploaded).
- Show images with signed URLs that expire in 60 seconds. Never make the bucket public.

## 6. Secrets and configuration
- Client has only `SUPABASE_URL` and anon key, passed with `--dart-define`.
- `.env`, keystores, `google-services.json` (if ever used) are in `.gitignore`.
- `service_role` key only inside Supabase Edge Function secrets.
- Never print tokens or keys in logs. Never ask the owner to paste a service key into chat.

## 7. Android hardening
- `android:allowBackup="false"`, `usesCleartextTraffic="false"`.
- Release build: R8/minify on. Keystore stored outside the repo with a backup kept by the owner.
- Request only needed permissions: `INTERNET`, `CAMERA` (via image_picker), notifications (Android 13+). Anything else needs owner approval.
- Keep dependencies pinned; review new packages (maintainer, recent updates, permissions) before adding.

## 8. Privacy of minors
- Leaderboard shows **nickname and avatar only**.
- No ads, no analytics, no crash reporters that send personal data. (If crash reporting is added later, it must exclude user data and be approved by the owner.)
- Collect the minimum: nickname, display name, grade, schedule, XP, submissions. No phone numbers, addresses, or location.
- Provide a way to delete a student's data (mentor action: delete student → cascades rows and storage objects).
- Photos of worksheets may include names or personal notes. Tell students not to include faces or personal information.

## 9. Game-lock module (Phase 4) rules
This module is powerful, so it is limited by design:
- Used **only** with the agreement of the student's parent/guardian, who is present during setup. The phone belongs to the parents.
- The Accessibility Service reads the **foreground package name only**. It must not read screen text, keystrokes, notifications, or other apps' content.
- The only data stored or sent: blocked-app list, "unlocked until" time, and counts of block events. No browsing history, no screenshots.
- A visible persistent notification shows when the blocker is active.
- Parents can disable the blocker with a parent PIN (kept on the device, hashed).
- Device admin is used only to prevent accidental uninstall. Document how to remove it.
- No remote control features, no hidden behavior, no data sent to third parties.

## 10. Incident basics
If a key leaks: rotate keys in Supabase, redeploy, check ledger and storage for suspicious rows. Keep a short `SECURITY_LOG` section in `STATE.md` for anything noteworthy.

## 11. Agent checklist before finishing any task
- [ ] New table → RLS enabled + policies + test
- [ ] New RPC → checks `auth.uid()`, validates input, limited grants
- [ ] No secrets in diff
- [ ] No new permissions without approval
- [ ] Nothing in the client can create or change XP
