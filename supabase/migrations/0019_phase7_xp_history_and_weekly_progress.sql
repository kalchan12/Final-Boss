-- Final Boss — Phase 7 Task 1: Student XP History & Weekly Submission Goal Progress
-- Derived from DATABASE.md, PLAN.md, and SECURITY.md.
-- Code-only migration; apply after 0018_phase4_game_lock.sql.

create or replace function public.get_my_xp_history(p_limit int default 20)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_safe_limit int := least(greatest(coalesce(p_limit, 20), 1), 50);
  v_rows jsonb;
begin
  if v_uid is null then
    raise exception 'Authentication required.';
  end if;

  if not exists (select 1 from public.profiles p where p.id = v_uid) then
    raise exception 'Profile not found.';
  end if;

  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'amount', x.amount,
        'reason', x.reason,
        'local_day', x.local_day
      )
      order by x.created_at desc
    ),
    '[]'::jsonb
  )
  into v_rows
  from (
    select xl.amount, xl.reason, xl.local_day, xl.created_at
    from public.xp_ledger xl
    where xl.student_id = v_uid
    order by xl.created_at desc
    limit v_safe_limit
  ) x;

  return v_rows;
end;
$$;

revoke all on function public.get_my_xp_history(int) from public;
grant execute on function public.get_my_xp_history(int) to authenticated;

-- Extend get_home_summary with student's Monday-Sunday approved submission goal progress.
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
        'xp_awarded', coalesce(ci.xp_awarded, 0)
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
    'weekly_approved_submissions', coalesce(v_weekly_approved, 0)
  );
end;
$$;

revoke all on function public.get_home_summary() from public;
grant execute on function public.get_home_summary() to authenticated;
