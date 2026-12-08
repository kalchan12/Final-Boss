-- Final Boss — Phase 2 Task 1: Quest Score RPC
-- Derived from DATABASE.md, GAMIFICATION.md section 7, and SECURITY.md.
-- Code-only migration; apply after 0007_phase1_mentor_overview.sql.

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
  elsif public.is_mentor_of(p_student) then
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
    v_consistency_pts := least(v_done::numeric / v_planned, 1.0) * 20.0;
  end if;
  v_streak_pts := (least(coalesce(v_streak, 0), 14)::numeric / 14.0) * 10.0;
  v_work_pts := least(v_approved::numeric / (2.0 * v_target), 1.0) * 20.0;
  v_effort := round(v_consistency_pts + v_streak_pts + v_work_pts, 1);

  if v_settings.final_exam_score is not null then
    v_readiness_pct := least(greatest(v_settings.final_exam_score, 0), 100);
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
      v_readiness_pct := least(greatest(coalesce(v_settings.baseline_readiness, 0), 0), 100);
    end if;
  end if;

  v_readiness := round(v_readiness_pct * 0.5, 1);
  v_total := round(least(greatest(v_effort + v_readiness, 0), 100))::int;

  if v_is_locked then
    v_tip := 'Final exam score recorded. Your Quest Score is locked as your final record.';
  elsif v_planned = 0 then
    v_tip := 'Plan and finish 2 study blocks this week to build Consistency points.';
  elsif v_consistency_pts < 14 then
    v_tip := 'Finish 2 more planned blocks this week to gain about 3 points.';
  elsif v_work_pts < 14 then
    v_tip := 'Upload 1 solved worksheet to raise your Work score.';
  elsif v_streak_pts < 8 then
    v_tip := 'Keep studying daily to raise your Streak points toward 10/10.';
  else
    v_tip := 'Great consistency! Aim higher on your next mock test to lift Readiness.';
  end if;

  return jsonb_build_object(
    'total', v_total,
    'effort', v_effort,
    'readiness', v_readiness,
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
