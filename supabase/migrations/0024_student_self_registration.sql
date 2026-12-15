-- Final Boss — Open Student Self-Registration Linked to Default or Selected Mentor
-- Security rules (SECURITY.md):
-- - Public registration can ONLY create 'student' profiles (never 'mentor').
-- - Every student profile is linked to a valid mentor_id (selected or default earliest mentor).
-- - Checks nickname availability before signUp and initializes student_settings + streaks atomically.
-- Code-only migration; apply after 0023_checkin_elapsed_and_logic_guards.sql.

create or replace function public.list_available_mentors()
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'id', p.id,
        'display_name', p.display_name,
        'nickname', p.nickname
      )
      order by p.created_at asc
    ),
    '[]'::jsonb
  )
  from public.profiles p
  where p.role = 'mentor';
$$;

revoke all on function public.list_available_mentors() from public;
grant execute on function public.list_available_mentors() to anon, authenticated;

create or replace function public.is_nickname_available(p_nickname text)
returns boolean
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_clean text := trim(coalesce(p_nickname, ''));
begin
  if length(v_clean) < 2 or length(v_clean) > 24 then
    return false;
  end if;

  return not exists (
    select 1
    from public.profiles p
    where lower(p.nickname) = lower(v_clean)
  );
end;
$$;

revoke all on function public.is_nickname_available(text) from public;
grant execute on function public.is_nickname_available(text) to anon, authenticated;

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
declare
  v_uid uuid := auth.uid();
  v_existing public.profiles%rowtype;
  v_display_name text := trim(coalesce(p_display_name, ''));
  v_nickname text := trim(coalesce(p_nickname, ''));
  v_grade int := coalesce(p_grade, 11);
  v_tz text := coalesce(nullif(trim(coalesce(p_timezone, '')), ''), 'Africa/Addis_Ababa');
  v_mentor_id uuid;
  v_today date;
begin
  if v_uid is null then
    raise exception 'Authentication required.';
  end if;

  -- Idempotent if caller already completed profile setup.
  select * into v_existing from public.profiles p where p.id = v_uid;
  if found then
    return jsonb_build_object(
      'id', v_existing.id,
      'role', v_existing.role,
      'display_name', v_existing.display_name,
      'nickname', v_existing.nickname,
      'avatar_key', v_existing.avatar_key,
      'mentor_id', v_existing.mentor_id,
      'timezone', v_existing.timezone
    );
  end if;

  if length(v_display_name) < 2 or length(v_display_name) > 60 then
    raise exception 'Display name must be 2-60 characters.';
  end if;

  if length(v_nickname) < 2 or length(v_nickname) > 24 then
    raise exception 'Nickname must be 2-24 characters.';
  end if;

  if v_grade < 1 or v_grade > 12 then
    raise exception 'Grade must be between 1 and 12.';
  end if;

  if p_mentor_id is not null then
    select p.id
    into v_mentor_id
    from public.profiles p
    where p.id = p_mentor_id
      and p.role = 'mentor';

    if v_mentor_id is null then
      raise exception 'Selected mentor account was not found.';
    end if;
  else
    select p.id
    into v_mentor_id
    from public.profiles p
    where p.role = 'mentor'
    order by p.created_at asc
    limit 1;

    if v_mentor_id is null then
      raise exception 'No mentor account is available yet. Ask your mentor to sign in first.';
    end if;
  end if;

  if exists (
    select 1
    from public.profiles p
    where lower(p.nickname) = lower(v_nickname)
  ) then
    raise exception 'That nickname is already taken. Choose another one.';
  end if;

  v_today := (now() at time zone v_tz)::date;

  insert into public.profiles (
    id,
    role,
    display_name,
    nickname,
    avatar_key,
    mentor_id,
    timezone
  )
  values (
    v_uid,
    'student',
    v_display_name,
    v_nickname,
    'default',
    v_mentor_id,
    v_tz
  )
  returning * into v_existing;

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

  return jsonb_build_object(
    'id', v_existing.id,
    'role', v_existing.role,
    'display_name', v_existing.display_name,
    'nickname', v_existing.nickname,
    'avatar_key', v_existing.avatar_key,
    'mentor_id', v_existing.mentor_id,
    'timezone', v_existing.timezone
  );
exception
  when unique_violation then
    raise exception 'That nickname is already taken. Choose another one.';
end;
$$;

revoke all on function public.complete_student_registration(text, text, uuid, int, text) from public;
grant execute on function public.complete_student_registration(text, text, uuid, int, text) to authenticated;
