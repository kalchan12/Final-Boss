# DATABASE.md

Supabase Postgres. Every table has RLS enabled. Clients can read what RLS allows, but **cannot write** to `xp_ledger`, `streaks`, `daily_quests`, `student_badges`. Those change only through `SECURITY DEFINER` functions.

Turn this file into numbered migrations in `supabase/migrations/`. Never edit an applied migration; add a new one.

## 1. Core tables (Phase 1)

```sql
create extension if not exists pgcrypto;

create table profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  role text not null check (role in ('mentor','student','parent')), -- 'parent' added in 0025
  display_name text not null,
  nickname text not null unique,            -- shown on the leaderboard
  avatar_key text not null default 'default',
  avatar_path text,                         -- optional {user_id}/avatar.jpg in private 'avatars' bucket (0025)
  mentor_id uuid references profiles(id),
  linked_student_id uuid references profiles(id) on delete set null, -- for 'parent' role (0025)
  timezone text not null default 'Africa/Addis_Ababa',
  created_at timestamptz not null default now(),
  check (
    (role = 'student' and mentor_id is not null and linked_student_id is null)
    or (role = 'mentor' and mentor_id is null and linked_student_id is null)
    or (role = 'parent' and mentor_id is null)
  )
);

create table student_settings (
  student_id uuid primary key references profiles(id) on delete cascade,
  grade int not null,
  exam_date date,
  weekly_submission_target int not null default 3,
  baseline_readiness numeric(5,2) not null default 0,   -- mentor estimate before first mock test
  final_exam_score numeric(5,2),                         -- set after the real exam; locks Quest Score
  double_xp_until timestamptz
);

create table subjects (
  id uuid primary key default gen_random_uuid(),
  mentor_id uuid not null references profiles(id) on delete cascade,
  name text not null,
  color text not null default '#7C5CFF',
  icon text not null default 'book',
  unique (mentor_id, name)
);

create table study_blocks (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references profiles(id) on delete cascade,
  subject_id uuid references subjects(id) on delete set null,
  title text not null,
  planned_date date not null,
  start_time time not null,
  duration_min int not null check (duration_min between 5 and 240),
  series_id uuid,                            -- groups "repeat weekly" copies
  created_by uuid not null references profiles(id),
  created_at timestamptz not null default now()
);
create index on study_blocks (student_id, planned_date);

create table check_ins (
  id uuid primary key default gen_random_uuid(),
  block_id uuid not null unique references study_blocks(id) on delete cascade,
  student_id uuid not null references profiles(id) on delete cascade,
  started_at timestamptz not null default now(),   -- server time
  completed_at timestamptz,
  status text not null default 'started' check (status in ('started','done')),
  actual_seconds int not null default 0 check (actual_seconds >= 0), -- added in 0023
  xp_awarded int not null default 0
);

create table submissions (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references profiles(id) on delete cascade,
  subject_id uuid references subjects(id) on delete set null,
  block_id uuid references study_blocks(id) on delete set null,
  storage_path text not null,                -- {student_id}/{uuid}.jpg in private bucket
  image_hash text not null,                  -- sha256 of compressed image, unique per student
  note text,
  work_source text not null default 'school_worksheet'
    check (work_source in ('school_worksheet', 'mentor_worksheet', 'student_question')), -- added in 0022
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  reviewer_id uuid references profiles(id),
  feedback text,
  bonus_xp int not null default 0 check (bonus_xp between 0 and 30),
  created_at timestamptz not null default now(),
  reviewed_at timestamptz
);
create index on submissions (student_id, created_at desc);
create index on submissions (status) where status = 'pending';

create table xp_ledger (                      -- append-only
  id bigint generated always as identity primary key,
  student_id uuid not null references profiles(id) on delete cascade,
  amount int not null,
  reason text not null,                      -- 'checkin','streak_daily','streak_conversion','submission','mock_test','quest','chest','bonus'
  ref_type text,
  ref_id uuid,
  dedupe_key text not null,                  -- e.g. 'checkin:<block_id>', 'streak:2026-12-09'
  local_day date not null,
  created_at timestamptz not null default now(),
  unique (student_id, dedupe_key)
);
create index on xp_ledger (student_id, local_day);

create table streaks (
  student_id uuid primary key references profiles(id) on delete cascade,
  current_streak int not null default 0,
  longest_streak int not null default 0,
  last_active_date date,
  freezes int not null default 0 check (freezes between 0 and 2),
  updated_at timestamptz not null default now()
);

create table game_config (                   -- tunable constants, see GAMIFICATION.md
  key text primary key,
  value numeric not null,
  description text
);
```

## 2. Phase 2 tables
```sql
create table mock_tests (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references profiles(id) on delete cascade,
  subject_id uuid references subjects(id) on delete set null,
  title text not null,
  taken_on date not null,
  score_pct numeric(5,2) not null check (score_pct between 0 and 100),
  notes text,
  created_by uuid not null references profiles(id),
  created_at timestamptz not null default now()
);

create table daily_quests (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references profiles(id) on delete cascade,
  quest_date date not null,
  kind text not null,                        -- 'first_block','submit_one','finish_all_blocks'
  target int not null default 1,
  progress int not null default 0,
  completed_at timestamptz,
  xp int not null,
  unique (student_id, quest_date, kind)
);

create table badges (code text primary key, title text not null, description text not null);
create table student_badges (
  student_id uuid references profiles(id) on delete cascade,
  code text references badges(code),
  earned_at timestamptz not null default now(),
  primary key (student_id, code)
);

create table prizes (
  id uuid primary key default gen_random_uuid(),
  mentor_id uuid not null references profiles(id) on delete cascade,
  week_start date not null,
  title text not null,
  reward_amount_etb int not null default 0 check (reward_amount_etb >= 0), -- added in 0021
  winner_id uuid references profiles(id) on delete set null,               -- FK updated in 0020
  awarded_at timestamptz,
  unique (mentor_id, week_start)
);
```

## 3. Phase 3 & 4 tables (migrations `0017`–`0018`)
- `questions`: `id`, `mentor_id`, `subject_id`, `text`, `options` (`jsonb` array, 2–6 items), `correct_index`, `explanation`, `created_at` (mentor-only direct RLS; students read via `get_practice_questions`).
- `question_attempts`: `id`, `student_id`, `question_id`, `chosen_index`, `correct`, `created_at` (read own/mentor; insert via `submit_question_attempt`).
- `game_lock_settings`: `student_id` PK, `blocked_packages` (`text[]`), `enabled`, `unlocked_until`, `blocked_event_count`, `fallback_code_hash`, `fallback_code_expires_at`, `updated_at`.

## 4. Helper functions
```sql
create function is_mentor_of(sid uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles p where p.id = sid and p.mentor_id = auth.uid());
$$;

create function local_today(sid uuid) returns date
language sql stable security definer set search_path = public as $$
  select (now() at time zone (select timezone from profiles where id = sid))::date;
$$;
```

## 5. RLS policies (pattern; write them for every table)
- `profiles`: user reads own row; mentor reads own students; students read **only** `id, nickname, avatar_key` of peers through `get_leaderboard` (not by direct select).
- `student_settings`: mentor read/write for own students; student read own.
- `subjects`: mentor full access to own; student read subjects of their mentor.
- `study_blocks`: student insert/update/delete own blocks **only for today or future dates** (plus `guard_checked_in_study_block` trigger in `0023` blocking update/delete once check-in starts); mentor read all of own students, insert for them.
- `check_ins`: student read own; **no direct insert/update** (RPC only); mentor read.
- `submissions`: student insert own with `status='pending'` only, read own; mentor read own students and update only via `review_submission`.
- `xp_ledger`, `streaks`, `daily_quests`, `student_badges`: select own (student) / own students (mentor); **no insert/update/delete from clients**.
- `mock_tests`: mentor full access for own students; student read own.
- `prizes`: mentor full access; students read.
- `game_config`: read for authenticated users; write only by mentor via SQL editor/migration.

Test each policy with a SQL script: "student A cannot see student B", "student cannot insert into xp_ledger".

## 6. RPC functions (all `SECURITY DEFINER`, `set search_path = public`)
| Function | Who | What it does |
|---|---|---|
| `award_xp(student, amount, reason, dedupe_key, ref_type, ref_id)` | internal only | inserts into ledger; ignores duplicates; applies double-XP window and daily cap for auto sources; returns awarded amount |
| `sync_streak(student)` | internal + called on app open | processes missed days: uses freezes, else converts streak to XP and resets (see GAMIFICATION.md) |
| `start_check_in(block_id)` | student | validates ownership, today, time window (start −10 min to end +30 min) |
| `complete_check_in(block_id)` | student | requires elapsed ≥ 80% within window; captures `actual_seconds`; awards XP; updates streak and quests; returns summary json |
| `submit_work(storage_path, image_hash, subject_id, block_id, note, work_source)` | student | rate limit (max 20/day), validates path prefix = own id, `image_hash` dedupe, mentor subject check, inserts pending row |
| `review_submission(id, approve, bonus_xp, feedback)` | mentor | verifies mentor-of-student; sets status; awards XP; updates quests |
| `add_mock_test(...)` | mentor | inserts test; awards XP; recomputes score |
| `get_home_summary()` | student | level, XP, streak, freezes, today's blocks (+ `actual_minutes`), quests, chest, weekly goal/prize, exam countdown |
| `open_daily_chest()` | student | opens Mystery Chest once all 3 daily quests are done and awards 5–25 random XP |
| `get_badges(student)` / `get_my_xp_history(limit)` | student / mentor | returns earned/locked badges and recent `xp_ledger` entries |
| `get_leaderboard(period)` | student/mentor | `period` = 'week' or 'all'; returns nickname, avatar, xp, level, streak, rank, weekly prize |
| `get_quest_score(student)` | student (own) / mentor | returns effort, readiness, total, and improvement tip |
| `get_mentor_overview()` | mentor | per student: Quest Score, streak, last active, pending reviews |
| `get_student_detail(student)` / `update_student_settings(...)` | mentor | 14-day adherence, XP history, upcoming blocks, exam/target/final-score lock |
| `set_weekly_prize` / `award_weekly_prize` / `get_weekly_prize_status` | mentor | manages weekly prize title, `reward_amount_etb`, and winner |
| `set_double_xp` / `get_double_xp_status` | mentor | activates or clears mentor-wide student `double_xp_until` window |
| `get_practice_questions` / `submit_question_attempt` | student | serves mentor MCQs without `correct_index` and awards +5 XP on first right answer |
| `get_game_lock_settings` / `sync_game_lock_settings` / fallback code RPCs | student / mentor | syncs Study Lock config/unlocks and 24h mentor fallback codes |
| `list_available_mentors` / `validate_registration_input` / `complete_user_registration` | anon / authenticated | powers 2-page multi-role registration (`student`, `mentor` via `mentor_invite_codes`, `parent` via student nickname) |
| `update_my_avatar_path` / `get_parent_overview` | authenticated / parent | binds optional `avatars` storage path and returns linked student overview (`linked: false` when unlinked, plus `avatar_path` and mentor attribution) |
| `link_parent_to_student` (`0026`) | parent | links or switches the signed-in parent profile to a student by Arena nickname |

Level is derived: `level = floor(sqrt(total_xp / 50)) + 1` (single SQL function `level_for_xp`).

## 7. Storage
- Bucket `submissions`: **private**, max 5 MB, allowed MIME `image/jpeg`, `image/png`.
  - Path: `{student_id}/{uuid}.jpg`.
  - Policies: student can insert/select objects where first folder = own id; mentor can select objects of own students. Use signed URLs (60 seconds) for display.
- Bucket `avatars`: **private**, max 5 MB, allowed MIME `image/jpeg`, `image/png` (`0025`, cohort read policy refined in `0026`).
  - Path: `{user_id}/avatar.jpg` (optional profile photo uploaded during registration or updated from `ProfileScreen`).
  - Policies: user inserts/updates/selects own folder; mentors, linked parents, and fellow cohort students/mentors can read authorized cohort avatars (`avatars_select_authorized`) via 60s signed URLs.

## 8. Account creation & management
Users can self-register from the 2-page `RegisterScreen` using Supabase Auth (`signUp`) + `complete_user_registration` (`0025`) as `student` (linked to selected/default mentor), `mentor` (requires an active invite code in `mentor_invite_codes`), or `parent` (linked to a student's Arena nickname for read-only progress). Mentors can also create students directly through `create-student` and manage password resets or cascade student/storage deletion through `manage-student`.
