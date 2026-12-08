-- Final Boss — Phase 1 Core RPCs (Check-ins, XP, Levels, Streaks)
-- Derived from DATABASE.md, GAMIFICATION.md, and SECURITY.md.
-- Code-only migration; apply after 0001_init.sql when Supabase project is ready.

-- ============================================================================
-- 1. Config & Level Helpers
-- ============================================================================

create or replace function public.cfg_num(p_key text, p_default numeric)
returns numeric
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(
    (select gc.value from public.game_config gc where gc.key = p_key),
    p_default
  );
$$;

revoke all on function public.cfg_num(text, numeric) from public, anon, authenticated;

create or replace function public.level_for_xp(p_total_xp int)
returns int
language sql
immutable
as $$
  select floor(sqrt(greatest(coalesce(p_total_xp, 0), 0)::numeric / 50.0))::int + 1;
$$;

create or replace function public.xp_for_level(p_level int)
returns int
language sql
immutable
as $$
  select (50 * power(greatest(coalesce(p_level, 1), 1) - 1, 2))::int;
$$;

revoke all on function public.level_for_xp(int) from public;
grant execute on function public.level_for_xp(int) to authenticated;

revoke all on function public.xp_for_level(int) from public;
grant execute on function public.xp_for_level(int) to authenticated;

-- ============================================================================
-- 2. Internal XP Ledger Writer (never directly callable by clients)
-- ============================================================================

create or replace function public.award_xp(
  p_student uuid,
  p_amount int,
  p_reason text,
  p_dedupe_key text,
  p_ref_type text default null,
  p_ref_id uuid default null
)
returns int
language plpgsql
security definer
set search_path = public
as $$
declare
  v_today date;
  v_amount int := coalesce(p_amount, 0);
  v_double_until timestamptz;
  v_auto_cap int;
  v_auto_used int;
  v_is_auto boolean;
begin
  if p_student is null or v_amount <= 0 or p_reason is null or p_dedupe_key is null then
    return 0;
  end if;

  if exists (
    select 1
    from public.xp_ledger xl
    where xl.student_id = p_student
      and xl.dedupe_key = p_dedupe_key
  ) then
    return 0;
  end if;

  v_today := (
    now() at time zone coalesce(
      (select p.timezone from public.profiles p where p.id = p_student),
      'Africa/Addis_Ababa'
    )
  )::date;

  -- Double-XP window applies to all sources except streak_conversion.
  select ss.double_xp_until
  into v_double_until
  from public.student_settings ss
  where ss.student_id = p_student;

  if v_double_until is not null
     and v_double_until > now()
     and p_reason <> 'streak_conversion' then
    v_amount := v_amount * 2;
  end if;

  -- Automatic XP sources share a daily cap; verified work & conversion are uncapped.
  v_is_auto := p_reason in ('checkin', 'streak_daily', 'quest', 'chest');
  if v_is_auto then
    v_auto_cap := public.cfg_num('auto_xp_daily_cap', 100)::int;
    select coalesce(sum(xl.amount), 0)
    into v_auto_used
    from public.xp_ledger xl
    where xl.student_id = p_student
      and xl.local_day = v_today
      and xl.reason in ('checkin', 'streak_daily', 'quest', 'chest');

    v_amount := least(v_amount, greatest(v_auto_cap - v_auto_used, 0));
  end if;

  if v_amount <= 0 then
    return 0;
  end if;

  insert into public.xp_ledger (
    student_id,
    amount,
    reason,
    ref_type,
    ref_id,
    dedupe_key,
    local_day
  )
  values (
    p_student,
    v_amount,
    p_reason,
    p_ref_type,
    p_ref_id,
    p_dedupe_key,
    v_today
  )
  on conflict (student_id, dedupe_key) do nothing;

  if not found then
    return 0;
  end if;

  return v_amount;
end;
$$;

revoke all on function public.award_xp(uuid, int, text, text, text, uuid) from public, anon, authenticated;

-- ============================================================================
-- 3. Streak Sync (lazy freeze usage + conversion XP on break)
-- ============================================================================

create or replace function public.sync_streak(p_student uuid default null)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_caller uuid := auth.uid();
  v_sid uuid;
  v_today date;
  v_streak public.streaks%rowtype;
  v_missed_days int := 0;
  v_freezes_used int := 0;
  v_streak_lost boolean := false;
  v_old_streak int := 0;
  v_conv_min int;
  v_conv_per_day int;
  v_conv_cap int;
  v_conv_xp int := 0;
begin
  if v_caller is null then
    raise exception 'Authentication required.';
  end if;

  -- Never accept another student's ID from a student caller.
  if p_student is null or p_student = v_caller then
    v_sid := v_caller;
  elsif public.is_mentor_of(p_student) then
    v_sid := p_student;
  else
    raise exception 'Not allowed to access this student streak.';
  end if;

  insert into public.streaks (student_id)
  values (v_sid)
  on conflict (student_id) do nothing;

  select *
  into v_streak
  from public.streaks s
  where s.student_id = v_sid
  for update;

  v_today := public.local_today(v_sid);

  if v_streak.current_streak > 0
     and v_streak.last_active_date is not null
     and v_streak.last_active_date < (v_today - 1) then
    v_missed_days := (v_today - 1) - v_streak.last_active_date;

    if v_streak.freezes >= v_missed_days then
      v_freezes_used := v_missed_days;
      update public.streaks
      set freezes = freezes - v_missed_days,
          last_active_date = v_today - 1,
          updated_at = now()
      where student_id = v_sid
      returning * into v_streak;
    else
      v_streak_lost := true;
      v_old_streak := v_streak.current_streak;
      v_conv_min := public.cfg_num('streak_conversion_min_days', 3)::int;
      v_conv_per_day := public.cfg_num('streak_conversion_xp_per_day', 2)::int;
      v_conv_cap := public.cfg_num('streak_conversion_xp_cap', 150)::int;

      if v_old_streak >= v_conv_min then
        v_conv_xp := least(v_old_streak * v_conv_per_day, v_conv_cap);
        v_conv_xp := public.award_xp(
          v_sid,
          v_conv_xp,
          'streak_conversion',
          'streak_conv:' || v_today::text || ':' || v_streak.last_active_date::text,
          'streak',
          v_sid
        );
      end if;

      update public.streaks
      set current_streak = 0,
          freezes = 0,
          updated_at = now()
      where student_id = v_sid
      returning * into v_streak;
    end if;
  end if;

  return jsonb_build_object(
    'current_streak', v_streak.current_streak,
    'longest_streak', v_streak.longest_streak,
    'freezes', v_streak.freezes,
    'freezes_used', v_freezes_used,
    'streak_lost', v_streak_lost,
    'old_streak', v_old_streak,
    'conversion_xp', v_conv_xp
  );
end;
$$;

revoke all on function public.sync_streak(uuid) from public;
grant execute on function public.sync_streak(uuid) to authenticated;

-- ============================================================================
-- 4. Study Block Check-in RPCs
-- ============================================================================

create or replace function public.start_check_in(p_block_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_block public.study_blocks%rowtype;
  v_existing public.check_ins%rowtype;
  v_tz text;
  v_today date;
  v_before_min int;
  v_after_min int;
  v_window_start timestamptz;
  v_window_end timestamptz;
begin
  if v_uid is null then
    raise exception 'Authentication required.';
  end if;
  if p_block_id is null then
    raise exception 'Study block id is required.';
  end if;

  select *
  into v_block
  from public.study_blocks sb
  where sb.id = p_block_id
    and sb.student_id = v_uid;

  if not found then
    raise exception 'Study block not found.';
  end if;

  select coalesce(p.timezone, 'Africa/Addis_Ababa')
  into v_tz
  from public.profiles p
  where p.id = v_uid;

  v_today := (now() at time zone v_tz)::date;
  if v_block.planned_date <> v_today then
    raise exception 'You can only check in to blocks planned for today.';
  end if;

  v_before_min := public.cfg_num('checkin_window_before_min', 10)::int;
  v_after_min := public.cfg_num('checkin_window_after_min', 30)::int;

  v_window_start := ((v_block.planned_date::timestamp + v_block.start_time) at time zone v_tz)
    - make_interval(mins => v_before_min);
  v_window_end := ((v_block.planned_date::timestamp + v_block.start_time) at time zone v_tz)
    + make_interval(mins => v_block.duration_min + v_after_min);

  if now() < v_window_start or now() > v_window_end then
    raise exception 'Check-in is only open from % min before start to % min after end.',
      v_before_min, v_after_min;
  end if;

  select *
  into v_existing
  from public.check_ins ci
  where ci.block_id = p_block_id
    and ci.student_id = v_uid
  for update;

  if found then
    if v_existing.status = 'done' then
      raise exception 'This study block is already completed.';
    end if;

    return jsonb_build_object(
      'id', v_existing.id,
      'block_id', v_existing.block_id,
      'started_at', v_existing.started_at,
      'status', v_existing.status,
      'duration_min', v_block.duration_min,
      'server_now', now()
    );
  end if;

  insert into public.check_ins (block_id, student_id, started_at, status)
  values (p_block_id, v_uid, now(), 'started')
  returning * into v_existing;

  return jsonb_build_object(
    'id', v_existing.id,
    'block_id', v_existing.block_id,
    'started_at', v_existing.started_at,
    'status', v_existing.status,
    'duration_min', v_block.duration_min,
    'server_now', now()
  );
end;
$$;

revoke all on function public.start_check_in(uuid) from public;
grant execute on function public.start_check_in(uuid) to authenticated;

create or replace function public.complete_check_in(p_block_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_block public.study_blocks%rowtype;
  v_ci public.check_ins%rowtype;
  v_streak public.streaks%rowtype;
  v_sync jsonb;
  v_tz text;
  v_today date;
  v_elapsed_sec numeric;
  v_required_sec numeric;
  v_min_pct numeric;
  v_checkin_xp int;
  v_first_bonus int;
  v_max_blocks int;
  v_done_today int;
  v_block_xp int := 0;
  v_first_xp int := 0;
  v_streak_per_day int;
  v_streak_cap int;
  v_milestone int;
  v_freeze_max int;
  v_new_streak int;
  v_new_freezes int;
  v_freeze_earned boolean := false;
  v_streak_xp int := 0;
  v_xp_before int;
  v_xp_after int;
  v_level_before int;
  v_level_after int;
begin
  if v_uid is null then
    raise exception 'Authentication required.';
  end if;
  if p_block_id is null then
    raise exception 'Study block id is required.';
  end if;

  v_sync := public.sync_streak(v_uid);

  select *
  into v_block
  from public.study_blocks sb
  where sb.id = p_block_id
    and sb.student_id = v_uid;

  if not found then
    raise exception 'Study block not found.';
  end if;

  select *
  into v_ci
  from public.check_ins ci
  where ci.block_id = p_block_id
    and ci.student_id = v_uid
  for update;

  if not found then
    raise exception 'Start the study session before finishing.';
  end if;

  if v_ci.status = 'done' then
    raise exception 'This study block is already completed.';
  end if;

  v_min_pct := public.cfg_num('checkin_min_elapsed_pct', 0.80);
  v_elapsed_sec := extract(epoch from (now() - v_ci.started_at));
  v_required_sec := (v_block.duration_min * 60)::numeric * v_min_pct;

  if v_elapsed_sec < v_required_sec then
    raise exception 'Keep studying! Wait until at least 80%% of planned time passes.';
  end if;

  select coalesce(p.timezone, 'Africa/Addis_Ababa')
  into v_tz
  from public.profiles p
  where p.id = v_uid;

  v_today := (now() at time zone v_tz)::date;

  select coalesce(sum(xl.amount), 0)::int
  into v_xp_before
  from public.xp_ledger xl
  where xl.student_id = v_uid;
  v_level_before := public.level_for_xp(v_xp_before);

  v_checkin_xp := public.cfg_num('checkin_xp', 10)::int;
  v_first_bonus := public.cfg_num('first_checkin_bonus_xp', 5)::int;
  v_max_blocks := public.cfg_num('checkin_max_blocks_per_day', 3)::int;

  select count(*)::int
  into v_done_today
  from public.check_ins ci
  where ci.student_id = v_uid
    and ci.status = 'done'
    and (ci.completed_at at time zone v_tz)::date = v_today;

  if v_done_today < v_max_blocks then
    v_block_xp := public.award_xp(
      v_uid,
      v_checkin_xp,
      'checkin',
      'checkin:' || p_block_id::text,
      'study_block',
      p_block_id
    );

    if v_done_today = 0 then
      v_first_xp := public.award_xp(
        v_uid,
        v_first_bonus,
        'checkin',
        'first_checkin:' || v_today::text,
        'study_block',
        p_block_id
      );
    end if;
  end if;

  select *
  into v_streak
  from public.streaks s
  where s.student_id = v_uid
  for update;

  v_new_streak := v_streak.current_streak;
  v_new_freezes := v_streak.freezes;

  if v_streak.last_active_date is distinct from v_today then
    v_new_streak := v_streak.current_streak + 1;
    v_milestone := public.cfg_num('streak_freeze_milestone_days', 5)::int;
    v_freeze_max := public.cfg_num('streak_freeze_max', 2)::int;

    if v_milestone > 0 and (v_new_streak % v_milestone) = 0 then
      v_new_freezes := least(v_streak.freezes + 1, v_freeze_max);
      v_freeze_earned := v_new_freezes > v_streak.freezes;
    end if;

    update public.streaks
    set current_streak = v_new_streak,
        longest_streak = greatest(longest_streak, v_new_streak),
        last_active_date = v_today,
        freezes = v_new_freezes,
        updated_at = now()
    where student_id = v_uid;

    v_streak_per_day := public.cfg_num('streak_daily_xp_per_day', 2)::int;
    v_streak_cap := public.cfg_num('streak_daily_xp_cap', 20)::int;
    v_streak_xp := public.award_xp(
      v_uid,
      least(least(v_new_streak, 10) * v_streak_per_day, v_streak_cap),
      'streak_daily',
      'streak:' || v_today::text,
      'streak',
      v_uid
    );
  end if;

  update public.check_ins
  set status = 'done',
      completed_at = now(),
      xp_awarded = v_block_xp + v_first_xp
  where id = v_ci.id;

  select coalesce(sum(xl.amount), 0)::int
  into v_xp_after
  from public.xp_ledger xl
  where xl.student_id = v_uid;
  v_level_after := public.level_for_xp(v_xp_after);

  return jsonb_build_object(
    'xp_gained', v_block_xp + v_first_xp + v_streak_xp,
    'block_xp', v_block_xp + v_first_xp,
    'streak_xp', v_streak_xp,
    'total_xp', v_xp_after,
    'level', v_level_after,
    'level_up', v_level_after > v_level_before,
    'streak', v_new_streak,
    'freezes', v_new_freezes,
    'freeze_earned', v_freeze_earned,
    'streak_sync', v_sync
  );
end;
$$;

revoke all on function public.complete_check_in(uuid) from public;
grant execute on function public.complete_check_in(uuid) to authenticated;
