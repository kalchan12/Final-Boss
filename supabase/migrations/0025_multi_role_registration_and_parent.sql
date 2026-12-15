-- Final Boss — Multi-Role Registration (Student, Mentor, Parent), Optional Profile Photo & Read-Only Parent Overview
-- Security rules (SECURITY.md):
-- - Mentor registration requires a valid server-side invite code hash in mentor_invite_codes (RLS deny-all for clients).
-- - Parent registration links to an existing student by Arena nickname and grants read-only overview access only.
-- - Optional profile photos are stored in private bucket 'avatars' under {user_id}/avatar.jpg (5 MB max, JPEG/PNG).
-- Code-only migration; apply after 0024_student_self_registration.sql.

alter table public.profiles
  add column if not exists linked_student_id uuid references public.profiles(id) on delete set null,
  add column if not exists avatar_path text;

do $$
declare
  v_con record;
begin
  for v_con in
    select conname
    from pg_constraint
    where conrelid = 'public.profiles'::regclass
      and contype = 'c'
  loop
    execute format('alter table public.profiles drop constraint if exists %I', v_con.conname);
  end loop;
end $$;

alter table public.profiles
  add constraint profiles_role_check
    check (role in ('mentor', 'student', 'parent')),
  add constraint profiles_role_links_check
    check (
      (role = 'student' and mentor_id is not null and linked_student_id is null)
      or (role = 'mentor' and mentor_id is null and linked_student_id is null)
      or (role = 'parent' and mentor_id is null)
    );

create table if not exists public.mentor_invite_codes (
  id uuid primary key default gen_random_uuid(),
  code_hash text not null unique,
  label text,
  active boolean not null default true,
  max_uses int check (max_uses is null or max_uses > 0),
  uses int not null default 0 check (uses >= 0),
  created_at timestamptz not null default now()
);

alter table public.mentor_invite_codes enable row level security;

-- Private storage bucket for optional profile avatars.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'avatars',
  'avatars',
  false,
  5242880,
  array['image/jpeg', 'image/png']
)
on conflict (id) do update
set
  public = false,
  file_size_limit = 5242880,
  allowed_mime_types = array['image/jpeg', 'image/png'];

drop policy if exists "avatars_insert_own" on storage.objects;
create policy "avatars_insert_own"
  on storage.objects
  for insert
  to authenticated
  with check (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "avatars_update_own" on storage.objects;
create policy "avatars_update_own"
  on storage.objects
  for update
  to authenticated
  using (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  )
  with check (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "avatars_select_authorized" on storage.objects;
create policy "avatars_select_authorized"
  on storage.objects
  for select
  to authenticated
  using (
    bucket_id = 'avatars'
    and (
      (storage.foldername(name))[1] = auth.uid()::text
      or exists (
        select 1
        from public.profiles p
        where p.id::text = (storage.foldername(name))[1]
          and (
            p.mentor_id = auth.uid()
            or exists (
              select 1
              from public.profiles parent_p
              where parent_p.id = auth.uid()
                and parent_p.role = 'parent'
                and parent_p.linked_student_id = p.id
            )
          )
      )
    )
  );

create or replace function public.is_parent_of(sid uuid)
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
      where p.id = auth.uid()
        and p.role = 'parent'
        and p.linked_student_id = sid
    );
$$;

revoke all on function public.is_parent_of(uuid) from public;
grant execute on function public.is_parent_of(uuid) to authenticated;

-- Allow parents to read their linked student's Quest Score via get_quest_score.
create or replace function public.get_quest_score(p_student uuid default null)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_caller uuid := auth.uid();
  v_sid uuid;
  v_tz text;
  v_today date;
  v_window_days int;
  v_window_start date;
  v_planned int := 0;
  v_done int := 0;
  v_approved int := 0;
  v_streak int := 0;
  v_settings public.student_settings%rowtype;
  v_target int;
  v_consistency_pts numeric := 0;
  v_streak_pts numeric := 0;
  v_work_pts numeric := 0;
  v_effort numeric := 0;
  v_readiness_pct numeric := 0;
  v_readiness numeric := 0;
  v_total int := 0;
  v_is_locked boolean := false;
  v_mock_weights numeric[] := array[0.5, 0.3, 0.2];
  v_weight_sum numeric := 0;
  v_weighted_sum numeric := 0;
  v_idx int := 0;
  v_mock record;
  v_tip text;
begin
  if v_caller is null then
    raise exception 'Authentication required.';
  end if;

  if p_student is null or p_student = v_caller then
    v_sid := v_caller;
  elsif public.is_mentor_of(p_student) or public.is_parent_of(p_student) then
    v_sid := p_student;
  else
    raise exception 'Not authorized to view this Quest Score.';
  end if;

  select coalesce(p.timezone, 'Africa/Addis_Ababa')
  into v_tz
  from public.profiles p
  where p.id = v_sid;

  v_today := (now() at time zone v_tz)::date;
  v_window_days := public.cfg_num('quest_score_window_days', 14)::int;
  v_window_start := v_today - (v_window_days - 1);

  select * into v_settings
  from public.student_settings ss
  where ss.student_id = v_sid;

  select coalesce(s.current_streak, 0)
  into v_streak
  from public.streaks s
  where s.student_id = v_sid;

  select count(*)::int
  into v_planned
  from public.study_blocks sb
  where sb.student_id = v_sid
    and sb.planned_date between v_window_start and v_today;

  select count(*)::int
  into v_done
  from public.study_blocks sb
  join public.check_ins ci on ci.block_id = sb.id and ci.status = 'done'
  where sb.student_id = v_sid
    and sb.planned_date between v_window_start and v_today;

  select count(*)::int
  into v_approved
  from public.submissions sub
  where sub.student_id = v_sid
    and sub.status = 'approved'
    and (sub.reviewed_at at time zone v_tz)::date >= v_window_start;

  v_target := greatest(coalesce(v_settings.weekly_submission_target, 3), 1);

  if v_planned > 0 then
    v_consistency_pts := least((v_done::numeric / v_planned::numeric) * 20.0, 20.0);
  else
    v_consistency_pts := 0;
  end if;

  v_streak_pts := least(v_streak::numeric, 14.0) / 14.0 * 10.0;
  v_work_pts := least(v_approved::numeric / (2.0 * v_target::numeric), 1.0) * 20.0;
  v_effort := round(v_consistency_pts + v_streak_pts + v_work_pts, 1);

  if v_settings.final_exam_score is not null then
    v_readiness_pct := v_settings.final_exam_score;
    v_is_locked := true;
  else
    for v_mock in
      select mt.score_pct
      from public.mock_tests mt
      where mt.student_id = v_sid
      order by mt.taken_on desc, mt.created_at desc
      limit 3
    loop
      v_idx := v_idx + 1;
      v_weighted_sum := v_weighted_sum + (v_mock.score_pct * v_mock_weights[v_idx]);
      v_weight_sum := v_weight_sum + v_mock_weights[v_idx];
    end loop;

    if v_weight_sum > 0 then
      v_readiness_pct := v_weighted_sum / v_weight_sum;
    else
      v_readiness_pct := coalesce(v_settings.baseline_readiness, 0);
    end if;
  end if;

  v_readiness := round(v_readiness_pct * 0.5, 1);
  v_total := least(100, greatest(0, round(v_effort + v_readiness)::int));

  if v_is_locked then
    v_tip := 'Final exam score recorded. Quest Score is locked.';
  elsif v_planned = 0 then
    v_tip := 'Add study blocks this week to build your Consistency score.';
  elsif v_consistency_pts <= v_work_pts and v_consistency_pts < 16 then
    v_tip := 'Finish 2 more planned blocks this week to gain ~3 points.';
  elsif v_work_pts < 16 then
    v_tip := 'Upload and pass 1 worksheet photo to gain ~3 points.';
  elsif v_streak < 7 then
    v_tip := 'Keep your daily streak alive to raise your Streak score.';
  else
    v_tip := 'Strong pace! Beat your last mock test score to push past ' || least(v_total + 5, 100)::text || '.';
  end if;

  return jsonb_build_object(
    'total', v_total,
    'effort', round(v_effort)::int,
    'readiness', round(v_readiness)::int,
    'consistency_pts', round(v_consistency_pts, 1),
    'streak_pts', round(v_streak_pts, 1),
    'work_pts', round(v_work_pts, 1),
    'readiness_pct', round(v_readiness_pct, 1),
    'is_locked', v_is_locked,
    'tip', v_tip
  );
end;
$$;

revoke all on function public.get_quest_score(uuid) from public;
grant execute on function public.get_quest_score(uuid) to authenticated;

create or replace function public.validate_registration_input(
  p_role text,
  p_nickname text,
  p_mentor_id uuid default null,
  p_mentor_code text default null,
  p_student_nickname text default null
)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_role text := lower(trim(coalesce(p_role, '')));
  v_nick text := trim(coalesce(p_nickname, ''));
  v_mentor_code text := trim(coalesce(p_mentor_code, ''));
  v_student_nick text := trim(coalesce(p_student_nickname, ''));
  v_code_hash text;
begin
  if v_role not in ('student', 'mentor', 'parent') then
    return jsonb_build_object('valid', false, 'error', 'Choose Student, Mentor, or Parent.');
  end if;

  if length(v_nick) < 2 or length(v_nick) > 24 then
    return jsonb_build_object('valid', false, 'error', 'Nickname must be 2 to 24 characters.');
  end if;

  if exists (select 1 from public.profiles p where lower(p.nickname) = lower(v_nick)) then
    return jsonb_build_object('valid', false, 'error', 'That nickname is already taken. Choose another one.');
  end if;

  if v_role = 'student' then
    if p_mentor_id is not null then
      if not exists (select 1 from public.profiles p where p.id = p_mentor_id and p.role = 'mentor') then
        return jsonb_build_object('valid', false, 'error', 'Selected mentor account was not found.');
      end if;
    elsif not exists (select 1 from public.profiles p where p.role = 'mentor') then
      return jsonb_build_object('valid', false, 'error', 'No mentor account is available yet. Ask your mentor to register first.');
    end if;
  elsif v_role = 'mentor' then
    if length(v_mentor_code) < 4 then
      return jsonb_build_object('valid', false, 'error', 'Enter a valid mentor invite code.');
    end if;
    v_code_hash := encode(digest(v_mentor_code, 'sha256'), 'hex');
    if not exists (
      select 1
      from public.mentor_invite_codes mic
      where mic.code_hash = v_code_hash
        and mic.active = true
        and (mic.max_uses is null or mic.uses < mic.max_uses)
    ) then
      return jsonb_build_object('valid', false, 'error', 'Invalid or expired mentor invite code.');
    end if;
  elsif v_role = 'parent' then
    if length(v_student_nick) < 2 then
      return jsonb_build_object('valid', false, 'error', 'Enter your student''s Arena nickname.');
    end if;
    if not exists (
      select 1
      from public.profiles p
      where p.role = 'student'
        and lower(p.nickname) = lower(v_student_nick)
    ) then
      return jsonb_build_object('valid', false, 'error', 'No student found with that nickname.');
    end if;
  end if;

  return jsonb_build_object('valid', true, 'error', null);
end;
$$;

revoke all on function public.validate_registration_input(text, text, uuid, text, text) from public;
grant execute on function public.validate_registration_input(text, text, uuid, text, text) to anon, authenticated;

create or replace function public.complete_user_registration(
  p_role text,
  p_display_name text,
  p_nickname text,
  p_mentor_id uuid default null,
  p_mentor_code text default null,
  p_student_nickname text default null,
  p_avatar_key text default 'default',
  p_avatar_path text default null,
  p_grade int default 11,
  p_timezone text default 'Africa/Addis_Ababa'
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_existing public.profiles%rowtype;
  v_role text := lower(trim(coalesce(p_role, 'student')));
  v_display_name text := trim(coalesce(p_display_name, ''));
  v_nickname text := trim(coalesce(p_nickname, ''));
  v_avatar_key text := coalesce(nullif(trim(coalesce(p_avatar_key, '')), ''), 'default');
  v_avatar_path text := nullif(trim(coalesce(p_avatar_path, '')), '');
  v_grade int := coalesce(p_grade, 11);
  v_tz text := coalesce(nullif(trim(coalesce(p_timezone, '')), ''), 'Africa/Addis_Ababa');
  v_mentor_id uuid := null;
  v_linked_student_id uuid := null;
  v_code_hash text;
  v_invite_id uuid;
  v_today date;
begin
  if v_uid is null then
    raise exception 'Authentication required.';
  end if;

  select * into v_existing from public.profiles p where p.id = v_uid;
  if found then
    return jsonb_build_object(
      'id', v_existing.id,
      'role', v_existing.role,
      'display_name', v_existing.display_name,
      'nickname', v_existing.nickname,
      'avatar_key', v_existing.avatar_key,
      'avatar_path', v_existing.avatar_path,
      'mentor_id', v_existing.mentor_id,
      'linked_student_id', v_existing.linked_student_id,
      'timezone', v_existing.timezone
    );
  end if;

  if v_role not in ('student', 'mentor', 'parent') then
    raise exception 'Invalid registration role.';
  end if;

  if length(v_display_name) < 2 or length(v_display_name) > 60 then
    raise exception 'Display name must be 2-60 characters.';
  end if;

  if length(v_nickname) < 2 or length(v_nickname) > 24 then
    raise exception 'Nickname must be 2-24 characters.';
  end if;

  if v_avatar_path is not null
     and (v_avatar_path like '%..%'
          or v_avatar_path !~ ('^' || v_uid::text || '/[A-Za-z0-9_-]+\.(jpg|jpeg|png)$')) then
    raise exception 'Invalid avatar storage path.';
  end if;

  if exists (
    select 1
    from public.profiles p
    where lower(p.nickname) = lower(v_nickname)
  ) then
    raise exception 'That nickname is already taken. Choose another one.';
  end if;

  if v_role = 'student' then
    if v_grade < 1 or v_grade > 12 then
      raise exception 'Grade must be between 1 and 12.';
    end if;

    if p_mentor_id is not null then
      select p.id into v_mentor_id
      from public.profiles p
      where p.id = p_mentor_id and p.role = 'mentor';
      if v_mentor_id is null then
        raise exception 'Selected mentor account was not found.';
      end if;
    else
      select p.id into v_mentor_id
      from public.profiles p
      where p.role = 'mentor'
      order by p.created_at asc
      limit 1;
      if v_mentor_id is null then
        raise exception 'No mentor account is available yet. Ask your mentor to register first.';
      end if;
    end if;
  elsif v_role = 'mentor' then
    if p_mentor_code is null or length(trim(p_mentor_code)) < 4 then
      raise exception 'Invalid or expired mentor invite code.';
    end if;

    v_code_hash := encode(digest(trim(p_mentor_code), 'sha256'), 'hex');
    select mic.id
    into v_invite_id
    from public.mentor_invite_codes mic
    where mic.code_hash = v_code_hash
      and mic.active = true
      and (mic.max_uses is null or mic.uses < mic.max_uses)
    for update;

    if v_invite_id is null then
      raise exception 'Invalid or expired mentor invite code.';
    end if;

    update public.mentor_invite_codes
    set uses = uses + 1
    where id = v_invite_id;
  elsif v_role = 'parent' then
    select p.id
    into v_linked_student_id
    from public.profiles p
    where p.role = 'student'
      and lower(p.nickname) = lower(trim(coalesce(p_student_nickname, '')))
    limit 1;

    if v_linked_student_id is null then
      raise exception 'No student found with that nickname.';
    end if;
  end if;

  v_today := (now() at time zone v_tz)::date;

  insert into public.profiles (
    id,
    role,
    display_name,
    nickname,
    avatar_key,
    avatar_path,
    mentor_id,
    linked_student_id,
    timezone
  )
  values (
    v_uid,
    v_role,
    v_display_name,
    v_nickname,
    v_avatar_key,
    v_avatar_path,
    v_mentor_id,
    v_linked_student_id,
    v_tz
  )
  returning * into v_existing;

  if v_role = 'student' then
    insert into public.student_settings (
      student_id,
      grade,
      exam_date,
      weekly_submission_target
    )
    values (
      v_uid,
      v_grade,
      v_today + 50,
      3
    )
    on conflict (student_id) do nothing;

    insert into public.streaks (
      student_id,
      current_streak,
      longest_streak,
      freezes
    )
    values (
      v_uid,
      0,
      0,
      0
    )
    on conflict (student_id) do nothing;
  end if;

  return jsonb_build_object(
    'id', v_existing.id,
    'role', v_existing.role,
    'display_name', v_existing.display_name,
    'nickname', v_existing.nickname,
    'avatar_key', v_existing.avatar_key,
    'avatar_path', v_existing.avatar_path,
    'mentor_id', v_existing.mentor_id,
    'linked_student_id', v_existing.linked_student_id,
    'timezone', v_existing.timezone
  );
exception
  when unique_violation then
    raise exception 'That nickname is already taken. Choose another one.';
end;
$$;

revoke all on function public.complete_user_registration(text, text, text, uuid, text, text, text, text, int, text) from public;
grant execute on function public.complete_user_registration(text, text, text, uuid, text, text, text, text, int, text) to authenticated;

-- Keep 0024 signature compatible as a wrapper.
create or replace function public.complete_student_registration(
  p_display_name text,
  p_nickname text,
  p_mentor_id uuid default null,
  p_grade int default 11,
  p_timezone text default 'Africa/Addis_Ababa'
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
begin
  return public.complete_user_registration(
    p_role => 'student',
    p_display_name => p_display_name,
    p_nickname => p_nickname,
    p_mentor_id => p_mentor_id,
    p_grade => p_grade,
    p_timezone => p_timezone
  );
end;
$$;

revoke all on function public.complete_student_registration(text, text, uuid, int, text) from public;
grant execute on function public.complete_student_registration(text, text, uuid, int, text) to authenticated;

create or replace function public.update_my_avatar_path(p_avatar_path text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_clean text := nullif(trim(coalesce(p_avatar_path, '')), '');
  v_row public.profiles%rowtype;
begin
  if v_uid is null then
    raise exception 'Authentication required.';
  end if;

  if v_clean is not null
     and (v_clean like '%..%'
          or v_clean !~ ('^' || v_uid::text || '/[A-Za-z0-9_-]+\.(jpg|jpeg|png)$')) then
    raise exception 'Invalid avatar storage path.';
  end if;

  update public.profiles
  set avatar_path = v_clean
  where id = v_uid
  returning * into v_row;

  if not found then
    raise exception 'Profile not found.';
  end if;

  return jsonb_build_object(
    'id', v_row.id,
    'role', v_row.role,
    'display_name', v_row.display_name,
    'nickname', v_row.nickname,
    'avatar_key', v_row.avatar_key,
    'avatar_path', v_row.avatar_path,
    'mentor_id', v_row.mentor_id,
    'linked_student_id', v_row.linked_student_id,
    'timezone', v_row.timezone
  );
end;
$$;

revoke all on function public.update_my_avatar_path(text) from public;
grant execute on function public.update_my_avatar_path(text) to authenticated;

-- Read-only overview for linked parents.
create or replace function public.get_parent_overview()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_parent public.profiles%rowtype;
  v_student public.profiles%rowtype;
  v_settings public.student_settings%rowtype;
  v_streak public.streaks%rowtype;
  v_today date;
  v_week_start date;
  v_total_xp int := 0;
  v_level int := 1;
  v_level_start_xp int := 0;
  v_next_level_xp int := 50;
  v_days_until_exam int;
  v_is_final_sprint boolean := false;
  v_today_planned int := 0;
  v_today_done int := 0;
  v_weekly_approved int := 0;
  v_quest_score jsonb;
  v_adherence jsonb;
  v_mocks jsonb;
begin
  if v_uid is null then
    raise exception 'Authentication required.';
  end if;

  select * into v_parent from public.profiles p where p.id = v_uid;
  if not found or v_parent.role <> 'parent' then
    raise exception 'Only parents can view the parent overview.';
  end if;

  if v_parent.linked_student_id is null then
    raise exception 'No student is linked to this parent account.';
  end if;

  select * into v_student
  from public.profiles p
  where p.id = v_parent.linked_student_id
    and p.role = 'student';

  if not found then
    raise exception 'Linked student account was not found.';
  end if;

  v_today := (now() at time zone coalesce(nullif(v_student.timezone, ''), 'Africa/Addis_Ababa'))::date;
  v_week_start := date_trunc('week', v_today)::date;

  select * into v_settings from public.student_settings ss where ss.student_id = v_student.id;
  select * into v_streak from public.streaks st where st.student_id = v_student.id;

  select coalesce(sum(xl.amount), 0)::int
  into v_total_xp
  from public.xp_ledger xl
  where xl.student_id = v_student.id;

  v_level := public.level_for_xp(v_total_xp);
  v_level_start_xp := public.xp_for_level(v_level);
  v_next_level_xp := public.xp_for_level(v_level + 1);

  if v_settings.exam_date is not null then
    v_days_until_exam := greatest((v_settings.exam_date - v_today), 0);
    v_is_final_sprint := v_days_until_exam <= public.cfg_num('final_sprint_days', 14)::int;
  end if;

  select
    count(*)::int,
    count(*) filter (where ci.status = 'done')::int
  into v_today_planned, v_today_done
  from public.study_blocks sb
  left join public.check_ins ci on ci.block_id = sb.id
  where sb.student_id = v_student.id
    and sb.planned_date = v_today;

  select count(*)::int
  into v_weekly_approved
  from public.submissions sub
  where sub.student_id = v_student.id
    and sub.status = 'approved'
    and (sub.reviewed_at at time zone coalesce(nullif(v_student.timezone, ''), 'Africa/Addis_Ababa'))::date >= v_week_start;

  v_quest_score := public.get_quest_score(v_student.id);

  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'date', d::date,
        'planned', (
          select count(*)::int from public.study_blocks sb
          where sb.student_id = v_student.id and sb.planned_date = d::date
        ),
        'done', (
          select count(*)::int
          from public.study_blocks sb
          join public.check_ins ci on ci.block_id = sb.id and ci.status = 'done'
          where sb.student_id = v_student.id and sb.planned_date = d::date
        )
      )
      order by d asc
    ),
    '[]'::jsonb
  )
  into v_adherence
  from generate_series(v_today - 13, v_today, interval '1 day') as d;

  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'id', m.id,
        'student_id', m.student_id,
        'title', m.title,
        'taken_on', m.taken_on,
        'score_pct', m.score_pct,
        'subject_id', m.subject_id,
        'subject_name', m.subject_name
      )
      order by m.taken_on desc
    ),
    '[]'::jsonb
  )
  into v_mocks
  from (
    select
      mt.id,
      mt.student_id,
      mt.title,
      mt.taken_on,
      mt.score_pct,
      mt.subject_id,
      sub.name as subject_name
    from public.mock_tests mt
    left join public.subjects sub on sub.id = mt.subject_id
    where mt.student_id = v_student.id
    order by mt.taken_on desc, mt.created_at desc
    limit 6
  ) m;

  return jsonb_build_object(
    'student_id', v_student.id,
    'student_display_name', v_student.display_name,
    'student_nickname', v_student.nickname,
    'avatar_key', v_student.avatar_key,
    'total_xp', v_total_xp,
    'level', v_level,
    'level_start_xp', v_level_start_xp,
    'next_level_xp', v_next_level_xp,
    'streak', coalesce(v_streak.current_streak, 0),
    'longest_streak', coalesce(v_streak.longest_streak, 0),
    'freezes', coalesce(v_streak.freezes, 0),
    'days_until_exam', v_days_until_exam,
    'is_final_sprint', v_is_final_sprint,
    'today_planned_blocks', v_today_planned,
    'today_done_blocks', v_today_done,
    'weekly_submission_target', greatest(1, coalesce(v_settings.weekly_submission_target, 3)),
    'weekly_approved_submissions', v_weekly_approved,
    'quest_score', v_quest_score,
    'adherence_last_14', v_adherence,
    'recent_mock_tests', v_mocks
  );
end;
$$;

revoke all on function public.get_parent_overview() from public;
grant execute on function public.get_parent_overview() to authenticated;
