-- Final Boss — Phase 4 Task 3: Game-Lock Sync & Fallback Code (DATABASE.md section 3, SECURITY.md section 9)
-- Code-only migration; apply after 0017_phase3_question_bank.sql.

create table if not exists public.game_lock_settings (
  student_id uuid primary key references public.profiles(id) on delete cascade,
  blocked_packages text[] not null default '{}',
  enabled boolean not null default false,
  unlocked_until timestamptz,
  blocked_event_count int not null default 0 check (blocked_event_count >= 0),
  fallback_code_hash text,
  fallback_code_expires_at timestamptz,
  updated_at timestamptz not null default now()
);

alter table public.game_lock_settings enable row level security;

drop policy if exists "game_lock_select_own_or_mentor" on public.game_lock_settings;
create policy "game_lock_select_own_or_mentor"
  on public.game_lock_settings
  for select
  to authenticated
  using (
    student_id = auth.uid()
    or public.is_mentor_of(student_id)
  );

-- Returns own row (without fallback_code_hash) or mentor's student row.
create or replace function public.get_game_lock_settings(
  p_student_id uuid default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_target uuid;
  v_row public.game_lock_settings%rowtype;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if p_student_id is null or p_student_id = v_uid then
    v_target := v_uid;
  elsif public.is_mentor_of(p_student_id) then
    v_target := p_student_id;
  else
    raise exception 'Not authorized';
  end if;

  select *
  into v_row
  from public.game_lock_settings gl
  where gl.student_id = v_target;

  if not found then
    return jsonb_build_object(
      'student_id', v_target,
      'blocked_packages', '[]'::jsonb,
      'enabled', false,
      'unlocked_until', null,
      'blocked_event_count', 0
    );
  end if;

  return jsonb_build_object(
    'student_id', v_row.student_id,
    'blocked_packages', to_jsonb(coalesce(v_row.blocked_packages, '{}')),
    'enabled', v_row.enabled,
    'unlocked_until', v_row.unlocked_until,
    'blocked_event_count', v_row.blocked_event_count
  );
end;
$$;

revoke all on function public.get_game_lock_settings(uuid) from public;
grant execute on function public.get_game_lock_settings(uuid) to authenticated;

-- Student syncs local device setup + blocked event count + optional today unlock.
-- Note: unlocked_until is capped at the end of today in the student's timezone.
create or replace function public.sync_game_lock_settings(
  p_enabled boolean,
  p_blocked_packages text[],
  p_blocked_event_count int,
  p_unlocked_until timestamptz default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_role text;
  v_tz text;
  v_today_end timestamptz;
  v_safe_unlock timestamptz := null;
  v_safe_count int := greatest(coalesce(p_blocked_event_count, 0), 0);
  v_row public.game_lock_settings%rowtype;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  select p.role, coalesce(p.timezone, 'Africa/Addis_Ababa')
  into v_role, v_tz
  from public.profiles p
  where p.id = v_uid;

  if v_role <> 'student' then
    raise exception 'Only students can sync device game-lock state';
  end if;

  -- End of student local day (23:59:59.999) in their configured timezone.
  v_today_end := (
    ((public.local_today(v_uid) + interval '1 day')::timestamp - interval '1 millisecond')
    at time zone v_tz
  );

  if p_unlocked_until is not null then
    v_safe_unlock := least(p_unlocked_until, v_today_end);
  end if;

  insert into public.game_lock_settings (
    student_id,
    enabled,
    blocked_packages,
    blocked_event_count,
    unlocked_until,
    updated_at
  )
  values (
    v_uid,
    coalesce(p_enabled, false),
    coalesce(p_blocked_packages, '{}'),
    v_safe_count,
    v_safe_unlock,
    now()
  )
  on conflict (student_id) do update
  set
    enabled = excluded.enabled,
    blocked_packages = excluded.blocked_packages,
    blocked_event_count = greatest(game_lock_settings.blocked_event_count, excluded.blocked_event_count),
    unlocked_until = case
      when excluded.unlocked_until is not null
        then greatest(coalesce(game_lock_settings.unlocked_until, '-infinity'::timestamptz), excluded.unlocked_until)
      else game_lock_settings.unlocked_until
    end,
    updated_at = now()
  returning * into v_row;

  return jsonb_build_object(
    'student_id', v_row.student_id,
    'blocked_packages', to_jsonb(coalesce(v_row.blocked_packages, '{}')),
    'enabled', v_row.enabled,
    'unlocked_until', v_row.unlocked_until,
    'blocked_event_count', v_row.blocked_event_count
  );
end;
$$;

revoke all on function public.sync_game_lock_settings(boolean, text[], int, timestamptz) from public;
grant execute on function public.sync_game_lock_settings(boolean, text[], int, timestamptz) to authenticated;

-- Mentor generates a one-time fallback unlock code valid for 24h (emergency use only).
create or replace function public.issue_game_lock_fallback_code(
  p_student_id uuid
)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_code text;
begin
  if v_uid is null or not public.is_mentor_of(p_student_id) then
    raise exception 'Not authorized';
  end if;

  v_code := upper(substr(encode(gen_random_bytes(4), 'hex'), 1, 6));

  insert into public.game_lock_settings (
    student_id,
    fallback_code_hash,
    fallback_code_expires_at,
    updated_at
  )
  values (
    p_student_id,
    encode(digest(v_code, 'sha256'), 'hex'),
    now() + interval '24 hours',
    now()
  )
  on conflict (student_id) do update
  set
    fallback_code_hash = excluded.fallback_code_hash,
    fallback_code_expires_at = excluded.fallback_code_expires_at,
    updated_at = now();

  return v_code;
end;
$$;

revoke all on function public.issue_game_lock_fallback_code(uuid) from public;
grant execute on function public.issue_game_lock_fallback_code(uuid) to authenticated;

-- Student redeems mentor fallback code; marks unlocked_until end of today and clears code.
create or replace function public.verify_game_lock_fallback_code(
  p_code text
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_tz text;
  v_today_end timestamptz;
  v_hash text;
  v_row public.game_lock_settings%rowtype;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if p_code is null or char_length(trim(p_code)) < 4 then
    return false;
  end if;

  v_hash := encode(digest(upper(trim(p_code)), 'sha256'), 'hex');

  select *
  into v_row
  from public.game_lock_settings gl
  where gl.student_id = v_uid;

  if not found
     or v_row.fallback_code_hash is null
     or v_row.fallback_code_expires_at is null
     or v_row.fallback_code_expires_at < now()
     or v_row.fallback_code_hash <> v_hash then
    return false;
  end if;

  select coalesce(p.timezone, 'Africa/Addis_Ababa')
  into v_tz
  from public.profiles p
  where p.id = v_uid;

  v_today_end := (
    ((public.local_today(v_uid) + interval '1 day')::timestamp - interval '1 millisecond')
    at time zone v_tz
  );

  update public.game_lock_settings
  set
    unlocked_until = v_today_end,
    fallback_code_hash = null,
    fallback_code_expires_at = null,
    updated_at = now()
  where student_id = v_uid;

  return true;
end;
$$;

revoke all on function public.verify_game_lock_fallback_code(text) from public;
grant execute on function public.verify_game_lock_fallback_code(text) to authenticated;
