-- Final Boss — Business Logic Integrity & Actual Studied Duration Capture
-- 1. Captures actual_seconds studied on check_ins (capped at planned duration).
-- 2. Enforces stale completion window + 80% elapsed check on complete_check_in.
-- 3. Locks study_blocks against student update/delete once check-in has started.
-- 4. Validates submit_work subject_id belongs to the student's mentor.
-- 5. Returns actual_minutes on get_home_summary().today_blocks.
-- Code-only migration; apply after 0022_submission_work_source.sql.

alter table public.check_ins
  add column if not exists actual_seconds int not null default 0
  check (actual_seconds >= 0);

-- Prevent students from editing/shrinking/deleting a study block after check-in begins.
create or replace function public.guard_checked_in_study_block()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is not null
     and auth.uid() = old.student_id
     and exists (
       select 1
       from public.check_ins ci
       where ci.block_id = old.id
     ) then
    raise exception 'Cannot modify or delete a study block once a check-in has started.';
  end if;

  if tg_op = 'DELETE' then
    return old;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_guard_checked_in_study_block on public.study_blocks;
create trigger trg_guard_checked_in_study_block
  before update or delete on public.study_blocks
  for each row
  execute function public.guard_checked_in_study_block();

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
  v_after_min int;
  v_window_deadline timestamptz;
  v_elapsed_sec numeric;
  v_required_sec numeric;
  v_min_pct numeric;
  v_actual_sec int := 0;
  v_actual_min int := 0;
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

  select coalesce(p.timezone, 'Africa/Addis_Ababa')
  into v_tz
  from public.profiles p
  where p.id = v_uid;

  v_today := (now() at time zone v_tz)::date;
  v_after_min := public.cfg_num('checkin_window_after_min', 30)::int;
  v_window_deadline := ((v_block.planned_date::timestamp + v_block.start_time) at time zone v_tz)
    + make_interval(mins => v_block.duration_min + v_after_min + 60);

  if now() > v_window_deadline then
    raise exception 'This study session expired past its completion window.';
  end if;

  v_min_pct := public.cfg_num('checkin_min_elapsed_pct', 0.80);
  v_elapsed_sec := extract(epoch from (now() - v_ci.started_at));
  v_required_sec := (v_block.duration_min * 60)::numeric * v_min_pct;

  if v_elapsed_sec < v_required_sec then
    raise exception 'Keep studying! Wait until at least 80%% of planned time passes.';
  end if;

  v_actual_sec := least(greatest(0, floor(v_elapsed_sec)::int), v_block.duration_min * 60);
  v_actual_min := (v_actual_sec / 60)::int;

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
      actual_seconds = v_actual_sec,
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
    'actual_seconds', v_actual_sec,
    'actual_minutes', v_actual_min,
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

-- Tighten submit_work so subject_id must belong to caller's mentor.
create or replace function public.submit_work(
  p_storage_path text,
  p_image_hash text,
  p_subject_id uuid default null,
  p_block_id uuid default null,
  p_note text default null,
  p_work_source text default 'school_worksheet'
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_today date;
  v_tz text;
  v_mentor_id uuid;
  v_limit int;
  v_today_count int;
  v_source text;
  v_row public.submissions%rowtype;
begin
  if v_uid is null then
    raise exception 'Authentication required.';
  end if;

  if p_storage_path is null
     or p_storage_path like '%..%'
     or p_storage_path !~ ('^' || v_uid::text || '/[A-Za-z0-9_-]+\.(jpg|jpeg|png)$') then
    raise exception 'Invalid submission storage path.';
  end if;

  if p_image_hash is null or p_image_hash !~ '^[0-9a-fA-F]{64}$' then
    raise exception 'Invalid image hash.';
  end if;

  v_source := coalesce(nullif(trim(p_work_source), ''), 'school_worksheet');
  if v_source not in ('school_worksheet', 'mentor_worksheet', 'student_question') then
    raise exception 'Invalid work source.';
  end if;

  select coalesce(p.timezone, 'Africa/Addis_Ababa'), p.mentor_id
  into v_tz, v_mentor_id
  from public.profiles p
  where p.id = v_uid;

  if p_subject_id is not null and not exists (
    select 1
    from public.subjects sub
    where sub.id = p_subject_id
      and sub.mentor_id = v_mentor_id
  ) then
    raise exception 'Invalid subject for your account.';
  end if;

  v_today := (now() at time zone v_tz)::date;
  v_limit := public.cfg_num('submission_daily_limit', 20)::int;

  select count(*)::int
  into v_today_count
  from public.submissions s
  where s.student_id = v_uid
    and (s.created_at at time zone v_tz)::date = v_today;

  if v_today_count >= v_limit then
    raise exception 'Daily upload limit reached (% per day).', v_limit;
  end if;

  if exists (
    select 1
    from public.submissions s
    where s.student_id = v_uid
      and s.image_hash = lower(p_image_hash)
  ) then
    raise exception 'You already uploaded this photo.';
  end if;

  insert into public.submissions (
    student_id,
    subject_id,
    block_id,
    storage_path,
    image_hash,
    note,
    work_source,
    status,
    bonus_xp
  )
  values (
    v_uid,
    p_subject_id,
    p_block_id,
    p_storage_path,
    lower(p_image_hash),
    nullif(trim(coalesce(p_note, '')), ''),
    v_source,
    'pending',
    0
  )
  returning * into v_row;

  return jsonb_build_object(
    'id', v_row.id,
    'student_id', v_row.student_id,
    'subject_id', v_row.subject_id,
    'block_id', v_row.block_id,
    'storage_path', v_row.storage_path,
    'note', v_row.note,
    'work_source', v_row.work_source,
    'status', v_row.status,
    'bonus_xp', v_row.bonus_xp,
    'created_at', v_row.created_at
  );
end;
$$;

revoke all on function public.submit_work(text, text, uuid, uuid, text, text) from public;
grant execute on function public.submit_work(text, text, uuid, uuid, text, text) to authenticated;

-- Include actual_minutes inside get_home_summary().today_blocks while keeping weekly_prize.
create or replace function public.get_home_summary()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_profile public.profiles%rowtype;
  v_sync jsonb;
  v_quests jsonb;
  v_today date;
  v_week_start date;
  v_week_end date;
  v_total_xp int;
  v_level int;
  v_level_start_xp int;
  v_next_level_xp int;
  v_streak public.streaks%rowtype;
  v_settings public.student_settings%rowtype;
  v_days_until_exam int;
  v_sprint_days int;
  v_is_final_sprint boolean := false;
  v_daily_target int;
  v_today_done int := 0;
  v_completed_quests int := 0;
  v_chest_opened boolean := false;
  v_weekly_approved int := 0;
  v_weekly_prize jsonb;
  v_blocks jsonb;
begin
  if v_uid is null then
    raise exception 'Authentication required.';
  end if;

  select * into v_profile from public.profiles p where p.id = v_uid;
  if not found then
    raise exception 'Profile not found.';
  end if;

  v_sync := public.sync_streak(v_uid);
  v_quests := public.sync_daily_quests(v_uid);
  v_today := public.local_today(v_uid);
  v_week_start := date_trunc('week', v_today)::date;
  v_week_end := v_week_start + 6;

  select coalesce(sum(xl.amount), 0)::int
  into v_total_xp
  from public.xp_ledger xl
  where xl.student_id = v_uid;

  v_level := public.level_for_xp(v_total_xp);
  v_level_start_xp := public.xp_for_level(v_level);
  v_next_level_xp := public.xp_for_level(v_level + 1);

  select * into v_streak from public.streaks s where s.student_id = v_uid;
  select * into v_settings from public.student_settings ss where ss.student_id = v_uid;

  v_sprint_days := public.cfg_num('final_sprint_days', 14)::int;
  v_daily_target := public.cfg_num('checkin_max_blocks_per_day', 3)::int;

  if v_settings.exam_date is not null then
    v_days_until_exam := greatest((v_settings.exam_date - v_today), 0);
    v_is_final_sprint := v_days_until_exam <= v_sprint_days;
  end if;

  select count(*)::int
  into v_today_done
  from public.study_blocks sb
  join public.check_ins ci on ci.block_id = sb.id and ci.status = 'done'
  where sb.student_id = v_uid
    and sb.planned_date = v_today;

  select count(*)::int
  into v_completed_quests
  from public.daily_quests dq
  where dq.student_id = v_uid
    and dq.quest_date = v_today
    and dq.completed_at is not null;

  v_chest_opened := exists (
    select 1 from public.xp_ledger xl
    where xl.student_id = v_uid
      and xl.dedupe_key = 'chest:' || v_today::text
  );

  select count(*)::int
  into v_weekly_approved
  from public.submissions sub
  where sub.student_id = v_uid
    and sub.status = 'approved'
    and (sub.reviewed_at at time zone coalesce(nullif(v_profile.timezone, ''), 'Africa/Addis_Ababa'))::date >= v_week_start;

  select jsonb_build_object(
    'title', pr.title,
    'reward_amount_etb', coalesce(pr.reward_amount_etb, 0),
    'week_start', pr.week_start,
    'week_end', v_week_end,
    'winner_nickname', wp.nickname,
    'awarded_at', pr.awarded_at
  )
  into v_weekly_prize
  from public.prizes pr
  left join public.profiles wp on wp.id = pr.winner_id
  where pr.mentor_id = v_profile.mentor_id
    and pr.week_start = v_week_start
  limit 1;

  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'id', sb.id,
        'title', sb.title,
        'planned_date', sb.planned_date,
        'start_time', sb.start_time,
        'duration_min', sb.duration_min,
        'subject_id', sb.subject_id,
        'subject_name', sub.name,
        'subject_color', sub.color,
        'subject_icon', sub.icon,
        'check_in_status', coalesce(ci.status, 'pending'),
        'xp_awarded', coalesce(ci.xp_awarded, 0),
        'actual_minutes', (coalesce(ci.actual_seconds, 0) / 60)::int
      )
      order by sb.start_time asc
    ),
    '[]'::jsonb
  )
  into v_blocks
  from public.study_blocks sb
  left join public.subjects sub on sub.id = sb.subject_id
  left join public.check_ins ci on ci.block_id = sb.id
  where sb.student_id = v_uid
    and sb.planned_date = v_today;

  return jsonb_build_object(
    'nickname', v_profile.nickname,
    'avatar_key', v_profile.avatar_key,
    'total_xp', v_total_xp,
    'level', v_level,
    'level_start_xp', v_level_start_xp,
    'next_level_xp', v_next_level_xp,
    'streak', coalesce(v_streak.current_streak, 0),
    'longest_streak', coalesce(v_streak.longest_streak, 0),
    'freezes', coalesce(v_streak.freezes, 0),
    'days_until_exam', v_days_until_exam,
    'is_final_sprint', v_is_final_sprint,
    'daily_target_blocks', v_daily_target,
    'today_done_blocks', v_today_done,
    'double_xp_active', (v_settings.double_xp_until is not null and v_settings.double_xp_until > now()),
    'streak_sync', v_sync,
    'today_blocks', v_blocks,
    'daily_quests', v_quests,
    'chest_ready', (v_completed_quests >= 3 and not v_chest_opened),
    'chest_opened', v_chest_opened,
    'weekly_submission_target', greatest(1, coalesce(v_settings.weekly_submission_target, 3)),
    'weekly_approved_submissions', coalesce(v_weekly_approved, 0),
    'weekly_prize', v_weekly_prize
  );
end;
$$;

revoke all on function public.get_home_summary() from public;
grant execute on function public.get_home_summary() to authenticated;
