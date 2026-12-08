-- Final Boss — Phase 2 Task 2: Final Sprint Mode in get_home_summary
-- Derived from GAMIFICATION.md section 7b and DESIGN.md.
-- Code-only migration; apply after 0008_phase2_quest_score.sql.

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
  v_today date;
  v_total_xp int;
  v_level int;
  v_level_start_xp int;
  v_next_level_xp int;
  v_streak public.streaks%rowtype;
  v_exam_date date;
  v_days_until_exam int;
  v_sprint_days int;
  v_is_final_sprint boolean := false;
  v_daily_target int;
  v_today_done int := 0;
  v_blocks jsonb;
begin
  if v_uid is null then
    raise exception 'Authentication required.';
  end if;

  select *
  into v_profile
  from public.profiles p
  where p.id = v_uid;

  if not found then
    raise exception 'Profile not found.';
  end if;

  v_sync := public.sync_streak(v_uid);
  v_today := public.local_today(v_uid);

  select coalesce(sum(xl.amount), 0)::int
  into v_total_xp
  from public.xp_ledger xl
  where xl.student_id = v_uid;

  v_level := public.level_for_xp(v_total_xp);
  v_level_start_xp := public.xp_for_level(v_level);
  v_next_level_xp := public.xp_for_level(v_level + 1);

  select *
  into v_streak
  from public.streaks s
  where s.student_id = v_uid;

  select ss.exam_date
  into v_exam_date
  from public.student_settings ss
  where ss.student_id = v_uid;

  v_sprint_days := public.cfg_num('final_sprint_days', 14)::int;
  v_daily_target := public.cfg_num('checkin_max_blocks_per_day', 3)::int;

  if v_exam_date is not null then
    v_days_until_exam := greatest((v_exam_date - v_today), 0);
    v_is_final_sprint := v_days_until_exam <= v_sprint_days;
  end if;

  select count(*)::int
  into v_today_done
  from public.study_blocks sb
  join public.check_ins ci on ci.block_id = sb.id and ci.status = 'done'
  where sb.student_id = v_uid
    and sb.planned_date = v_today;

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
    'streak_sync', v_sync,
    'today_blocks', v_blocks
  );
end;
$$;

revoke all on function public.get_home_summary() from public;
grant execute on function public.get_home_summary() to authenticated;
