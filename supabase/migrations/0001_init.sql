-- Final Boss — Initial Schema Migration (Phase 0)
-- Derived from DATABASE.md and SECURITY.md (SECURITY > DATABASE).
-- Apply via Supabase SQL Editor or `supabase db push` (never run automatically by agent).

create extension if not exists pgcrypto;

-- ============================================================================
-- 1. Core tables (Phase 1)
-- ============================================================================

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  role text not null check (role in ('mentor', 'student')),
  display_name text not null,
  nickname text not null unique,
  avatar_key text not null default 'default',
  mentor_id uuid references public.profiles(id),
  timezone text not null default 'Africa/Addis_Ababa',
  created_at timestamptz not null default now(),
  check (
    (role = 'student' and mentor_id is not null)
    or (role = 'mentor' and mentor_id is null)
  )
);

create table if not exists public.student_settings (
  student_id uuid primary key references public.profiles(id) on delete cascade,
  grade int not null,
  exam_date date,
  weekly_submission_target int not null default 3,
  baseline_readiness numeric(5,2) not null default 0,
  final_exam_score numeric(5,2),
  double_xp_until timestamptz
);

create table if not exists public.subjects (
  id uuid primary key default gen_random_uuid(),
  mentor_id uuid not null references public.profiles(id) on delete cascade,
  name text not null,
  color text not null default '#7C5CFF',
  icon text not null default 'book',
  unique (mentor_id, name)
);

create table if not exists public.study_blocks (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  subject_id uuid references public.subjects(id) on delete set null,
  title text not null,
  planned_date date not null,
  start_time time not null,
  duration_min int not null check (duration_min between 5 and 240),
  series_id uuid,
  created_by uuid not null references public.profiles(id),
  created_at timestamptz not null default now()
);
create index if not exists study_blocks_student_date_idx
  on public.study_blocks (student_id, planned_date);

create table if not exists public.check_ins (
  id uuid primary key default gen_random_uuid(),
  block_id uuid not null unique references public.study_blocks(id) on delete cascade,
  student_id uuid not null references public.profiles(id) on delete cascade,
  started_at timestamptz not null default now(),
  completed_at timestamptz,
  status text not null default 'started' check (status in ('started', 'done')),
  xp_awarded int not null default 0
);
create index if not exists check_ins_student_started_idx
  on public.check_ins (student_id, started_at desc);

create table if not exists public.submissions (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  subject_id uuid references public.subjects(id) on delete set null,
  block_id uuid references public.study_blocks(id) on delete set null,
  storage_path text not null,
  image_hash text,
  note text,
  status text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
  reviewer_id uuid references public.profiles(id),
  feedback text,
  bonus_xp int not null default 0 check (bonus_xp between 0 and 30),
  created_at timestamptz not null default now(),
  reviewed_at timestamptz
);
create index if not exists submissions_student_created_idx
  on public.submissions (student_id, created_at desc);
create index if not exists submissions_pending_idx
  on public.submissions (status) where status = 'pending';
create unique index if not exists submissions_student_image_hash_uidx
  on public.submissions (student_id, image_hash)
  where image_hash is not null;

create table if not exists public.xp_ledger (
  id bigint generated always as identity primary key,
  student_id uuid not null references public.profiles(id) on delete cascade,
  amount int not null,
  reason text not null,
  ref_type text,
  ref_id uuid,
  dedupe_key text not null,
  local_day date not null,
  created_at timestamptz not null default now(),
  unique (student_id, dedupe_key)
);
create index if not exists xp_ledger_student_day_idx
  on public.xp_ledger (student_id, local_day);

create table if not exists public.streaks (
  student_id uuid primary key references public.profiles(id) on delete cascade,
  current_streak int not null default 0,
  longest_streak int not null default 0,
  last_active_date date,
  freezes int not null default 0 check (freezes between 0 and 2),
  updated_at timestamptz not null default now()
);

create table if not exists public.game_config (
  key text primary key,
  value numeric not null,
  description text
);

-- ============================================================================
-- 2. Phase 2 tables (schema ready; Phase 4 tables intentionally omitted)
-- ============================================================================

create table if not exists public.mock_tests (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  subject_id uuid references public.subjects(id) on delete set null,
  title text not null,
  taken_on date not null,
  score_pct numeric(5,2) not null check (score_pct between 0 and 100),
  notes text,
  created_by uuid not null references public.profiles(id),
  created_at timestamptz not null default now()
);
create index if not exists mock_tests_student_taken_idx
  on public.mock_tests (student_id, taken_on desc);

create table if not exists public.daily_quests (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  quest_date date not null,
  kind text not null,
  target int not null default 1,
  progress int not null default 0,
  completed_at timestamptz,
  xp int not null,
  unique (student_id, quest_date, kind)
);

create table if not exists public.badges (
  code text primary key,
  title text not null,
  description text not null
);

create table if not exists public.student_badges (
  student_id uuid not null references public.profiles(id) on delete cascade,
  code text not null references public.badges(code),
  earned_at timestamptz not null default now(),
  primary key (student_id, code)
);

create table if not exists public.prizes (
  id uuid primary key default gen_random_uuid(),
  mentor_id uuid not null references public.profiles(id) on delete cascade,
  week_start date not null,
  title text not null,
  winner_id uuid references public.profiles(id),
  awarded_at timestamptz,
  unique (mentor_id, week_start)
);

-- ============================================================================
-- 3. Helper functions
-- ============================================================================

create or replace function public.is_mentor_of(sid uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select auth.uid() is not null
    and sid is not null
    and exists (
      select 1
      from public.profiles p
      where p.id = sid
        and p.mentor_id = auth.uid()
    );
$$;

create or replace function public.local_today(sid uuid)
returns date
language sql
stable
security definer
set search_path = public
as $$
  select case
    when auth.uid() is null or sid is null then null::date
    when sid <> auth.uid() and not public.is_mentor_of(sid) then null::date
    else (
      now() at time zone coalesce(
        (select p.timezone from public.profiles p where p.id = sid),
        'Africa/Addis_Ababa'
      )
    )::date
  end;
$$;

revoke all on function public.is_mentor_of(uuid) from public;
grant execute on function public.is_mentor_of(uuid) to authenticated;

revoke all on function public.local_today(uuid) from public;
grant execute on function public.local_today(uuid) to authenticated;

-- ============================================================================
-- 4. Enable RLS on every table & define policies (deny by default)
-- ============================================================================

alter table public.profiles enable row level security;
alter table public.student_settings enable row level security;
alter table public.subjects enable row level security;
alter table public.study_blocks enable row level security;
alter table public.check_ins enable row level security;
alter table public.submissions enable row level security;
alter table public.xp_ledger enable row level security;
alter table public.streaks enable row level security;
alter table public.game_config enable row level security;
alter table public.mock_tests enable row level security;
alter table public.daily_quests enable row level security;
alter table public.badges enable row level security;
alter table public.student_badges enable row level security;
alter table public.prizes enable row level security;

-- profiles: user reads own row; mentor reads own students.
-- Peer leaderboard access goes through get_leaderboard RPC in Phase 1.
create policy profiles_select_own_or_mentor
  on public.profiles for select
  to authenticated
  using (id = auth.uid() or mentor_id = auth.uid());

-- student_settings: student reads own; mentor reads/writes own students.
create policy student_settings_select_own_or_mentor
  on public.student_settings for select
  to authenticated
  using (student_id = auth.uid() or public.is_mentor_of(student_id));

create policy student_settings_insert_mentor
  on public.student_settings for insert
  to authenticated
  with check (public.is_mentor_of(student_id));

create policy student_settings_update_mentor
  on public.student_settings for update
  to authenticated
  using (public.is_mentor_of(student_id))
  with check (public.is_mentor_of(student_id));

create policy student_settings_delete_mentor
  on public.student_settings for delete
  to authenticated
  using (public.is_mentor_of(student_id));

-- subjects: mentor manages own; student reads subjects of their mentor.
create policy subjects_select_mentor_or_student
  on public.subjects for select
  to authenticated
  using (
    mentor_id = auth.uid()
    or exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.mentor_id = subjects.mentor_id
    )
  );

create policy subjects_insert_mentor
  on public.subjects for insert
  to authenticated
  with check (
    mentor_id = auth.uid()
    and exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.role = 'mentor'
    )
  );

create policy subjects_update_mentor
  on public.subjects for update
  to authenticated
  using (mentor_id = auth.uid())
  with check (mentor_id = auth.uid());

create policy subjects_delete_mentor
  on public.subjects for delete
  to authenticated
  using (mentor_id = auth.uid());

-- study_blocks: student manages own blocks for today or future;
-- mentor reads own students' blocks and can insert for today or future.
create policy study_blocks_select_own_or_mentor
  on public.study_blocks for select
  to authenticated
  using (student_id = auth.uid() or public.is_mentor_of(student_id));

create policy study_blocks_insert_student_or_mentor
  on public.study_blocks for insert
  to authenticated
  with check (
    created_by = auth.uid()
    and (student_id = auth.uid() or public.is_mentor_of(student_id))
    and planned_date >= public.local_today(student_id)
  );

create policy study_blocks_update_student_future
  on public.study_blocks for update
  to authenticated
  using (
    student_id = auth.uid()
    and planned_date >= public.local_today(student_id)
  )
  with check (
    student_id = auth.uid()
    and planned_date >= public.local_today(student_id)
  );

create policy study_blocks_delete_student_future
  on public.study_blocks for delete
  to authenticated
  using (
    student_id = auth.uid()
    and planned_date >= public.local_today(student_id)
  );

-- check_ins: read-only from clients; mutations via RPC only.
create policy check_ins_select_own_or_mentor
  on public.check_ins for select
  to authenticated
  using (student_id = auth.uid() or public.is_mentor_of(student_id));

-- submissions: read own or mentor's students; mutations via submit_work / review_submission RPCs.
create policy submissions_select_own_or_mentor
  on public.submissions for select
  to authenticated
  using (student_id = auth.uid() or public.is_mentor_of(student_id));

-- xp_ledger, streaks, daily_quests, student_badges: read-only for clients.
create policy xp_ledger_select_own_or_mentor
  on public.xp_ledger for select
  to authenticated
  using (student_id = auth.uid() or public.is_mentor_of(student_id));

create policy streaks_select_own_or_mentor
  on public.streaks for select
  to authenticated
  using (student_id = auth.uid() or public.is_mentor_of(student_id));

create policy daily_quests_select_own_or_mentor
  on public.daily_quests for select
  to authenticated
  using (student_id = auth.uid() or public.is_mentor_of(student_id));

create policy student_badges_select_own_or_mentor
  on public.student_badges for select
  to authenticated
  using (student_id = auth.uid() or public.is_mentor_of(student_id));

-- badges and game_config: readable by authenticated users only.
create policy badges_select_authenticated
  on public.badges for select
  to authenticated
  using (true);

create policy game_config_select_authenticated
  on public.game_config for select
  to authenticated
  using (true);

-- mock_tests: mentor full access for own students; student reads own.
create policy mock_tests_select_own_or_mentor
  on public.mock_tests for select
  to authenticated
  using (student_id = auth.uid() or public.is_mentor_of(student_id));

create policy mock_tests_insert_mentor
  on public.mock_tests for insert
  to authenticated
  with check (
    created_by = auth.uid()
    and public.is_mentor_of(student_id)
  );

create policy mock_tests_update_mentor
  on public.mock_tests for update
  to authenticated
  using (public.is_mentor_of(student_id))
  with check (public.is_mentor_of(student_id));

create policy mock_tests_delete_mentor
  on public.mock_tests for delete
  to authenticated
  using (public.is_mentor_of(student_id));

-- prizes: mentor full access for own prizes; students read their mentor's prizes.
create policy prizes_select_mentor_or_student
  on public.prizes for select
  to authenticated
  using (
    mentor_id = auth.uid()
    or exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.mentor_id = prizes.mentor_id
    )
  );

create policy prizes_insert_mentor
  on public.prizes for insert
  to authenticated
  with check (
    mentor_id = auth.uid()
    and exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.role = 'mentor'
    )
  );

create policy prizes_update_mentor
  on public.prizes for update
  to authenticated
  using (mentor_id = auth.uid())
  with check (mentor_id = auth.uid());

create policy prizes_delete_mentor
  on public.prizes for delete
  to authenticated
  using (mentor_id = auth.uid());

-- ============================================================================
-- 5. Storage bucket & policies (private bucket: submissions)
-- ============================================================================

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'submissions',
  'submissions',
  false,
  5242880, -- 5 MB
  array['image/jpeg', 'image/png']
)
on conflict (id) do nothing;

create policy storage_submissions_insert_own
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'submissions'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy storage_submissions_select_own_or_mentor
  on storage.objects for select
  to authenticated
  using (
    bucket_id = 'submissions'
    and (
      (storage.foldername(name))[1] = auth.uid()::text
      or (
        (storage.foldername(name))[1] ~ '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$'
        and public.is_mentor_of(((storage.foldername(name))[1])::uuid)
      )
    )
  );

-- ============================================================================
-- 6. Seed game_config defaults (from GAMIFICATION.md)
-- ============================================================================

insert into public.game_config (key, value, description) values
  ('checkin_xp', 10, 'Base XP for completing a planned study block'),
  ('first_checkin_bonus_xp', 5, 'Extra XP for the first completed block of the day'),
  ('checkin_max_blocks_per_day', 3, 'Max XP-bearing study blocks per local day'),
  ('checkin_min_elapsed_pct', 0.80, 'Minimum fraction of planned duration required to finish'),
  ('checkin_window_before_min', 10, 'Minutes before planned start a check-in may begin'),
  ('checkin_window_after_min', 30, 'Minutes after planned end a check-in may begin'),
  ('streak_daily_xp_per_day', 2, 'Daily streak bonus multiplier per streak day'),
  ('streak_daily_xp_cap', 20, 'Maximum daily streak bonus XP'),
  ('streak_freeze_milestone_days', 5, 'Earn 1 freeze every N consecutive streak days'),
  ('streak_freeze_max', 2, 'Maximum stored streak freezes'),
  ('streak_conversion_min_days', 3, 'Minimum streak length required for conversion XP on loss'),
  ('streak_conversion_xp_per_day', 2, 'Conversion XP per streak day when streak breaks'),
  ('streak_conversion_xp_cap', 150, 'Maximum conversion XP when streak breaks'),
  ('auto_xp_daily_cap', 100, 'Daily cap for automatic XP sources (check-ins, streaks, quests, chest)'),
  ('submission_base_xp', 20, 'XP awarded when a worksheet submission is approved'),
  ('submission_max_bonus_xp', 30, 'Maximum bonus XP a mentor can award on a submission'),
  ('submission_daily_limit', 20, 'Maximum submissions a student can send per day'),
  ('mock_test_boss_bonus_xp', 25, 'Bonus XP when mock test beats previous score'),
  ('quest_first_block_xp', 10, 'Daily quest XP: complete first block'),
  ('quest_submit_one_xp', 10, 'Daily quest XP: submit one worksheet'),
  ('quest_finish_all_xp', 15, 'Daily quest XP: finish all planned blocks'),
  ('chest_min_xp', 5, 'Minimum mystery chest XP reward'),
  ('chest_max_xp', 25, 'Maximum mystery chest XP reward'),
  ('quest_score_window_days', 14, 'Rolling days window for Quest Score effort metrics'),
  ('final_sprint_days', 14, 'Days before exam_date when Final Sprint mode activates')
on conflict (key) do nothing;
