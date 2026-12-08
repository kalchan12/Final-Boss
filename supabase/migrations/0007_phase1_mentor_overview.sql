-- Final Boss — Phase 1 Mentor Dashboard Overview RPC
-- Derived from DATABASE.md, GAMIFICATION.md, and DESIGN.md.
-- Code-only migration; apply after 0006_phase1_leaderboard.sql.

create or replace function public.get_mentor_overview()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_role text;
  v_window_days int;
  v_student record;
  v_today date;
  v_week_start date;
  v_window_start date;
  v_planned int;
  v_done int;
  v_approved int;
  v_target int;
  v_effort numeric;
  v_readiness numeric;
  v_quest_score int;
  v_xp_week int;
  v_total_xp int;
  v_pending int;
  v_streak public.streaks%rowtype;
  v_settings public.student_settings%rowtype;
  v_items jsonb := '[]'::jsonb;
begin
  if v_uid is null then
    raise exception 'Authentication required.';
  end if;

  select p.role into v_role from public.profiles p where p.id = v_uid;
  if v_role <> 'mentor' then
    raise exception 'Only mentors can view the mentor overview.';
  end if;

  v_window_days := public.cfg_num('quest_score_window_days', 14)::int;

  for v_student in
    select p.id, p.display_name, p.nickname, p.avatar_key, p.timezone
    from public.profiles p
    where p.role = 'student'
      and p.mentor_id = v_uid
    order by p.created_at asc
  loop
    perform public.sync_streak(v_student.id);

    v_today := public.local_today(v_student.id);
    v_week_start := date_trunc('week', v_today)::date;
    v_window_start := v_today - (v_window_days - 1);

    select * into v_streak
    from public.streaks s
    where s.student_id = v_student.id;

    select * into v_settings
    from public.student_settings ss
    where ss.student_id = v_student.id;

    select coalesce(sum(xl.amount), 0)::int
    into v_xp_week
    from public.xp_ledger xl
    where xl.student_id = v_student.id
      and xl.local_day >= v_week_start;

    select coalesce(sum(xl.amount), 0)::int
    into v_total_xp
    from public.xp_ledger xl
    where xl.student_id = v_student.id;

    select count(*)::int
    into v_pending
    from public.submissions sub
    where sub.student_id = v_student.id
      and sub.status = 'pending';

    -- Quest Score Effort (0-50)
    select count(*)::int
    into v_planned
    from public.study_blocks sb
    where sb.student_id = v_student.id
      and sb.planned_date between v_window_start and v_today;

    select count(*)::int
    into v_done
    from public.study_blocks sb
    join public.check_ins ci on ci.block_id = sb.id and ci.status = 'done'
    where sb.student_id = v_student.id
      and sb.planned_date between v_window_start and v_today;

    select count(*)::int
    into v_approved
    from public.submissions sub
    where sub.student_id = v_student.id
      and sub.status = 'approved'
      and (sub.reviewed_at at time zone coalesce(v_student.timezone, 'Africa/Addis_Ababa'))::date >= v_window_start;

    v_target := greatest(coalesce(v_settings.weekly_submission_target, 3), 1);
    v_effort :=
      (case when v_planned > 0 then least(v_done::numeric / v_planned, 1.0) * 20.0 else 0.0 end)
      + (least(coalesce(v_streak.current_streak, 0), 14)::numeric / 14.0 * 10.0)
      + (least(v_approved::numeric / (2.0 * v_target), 1.0) * 20.0);

    v_readiness := coalesce(v_settings.final_exam_score, v_settings.baseline_readiness, 0) * 0.5;
    v_quest_score := round(least(greatest(v_effort + v_readiness, 0), 100))::int;

    v_items := v_items || jsonb_build_object(
      'student_id', v_student.id,
      'display_name', v_student.display_name,
      'nickname', v_student.nickname,
      'avatar_key', v_student.avatar_key,
      'quest_score', v_quest_score,
      'streak', coalesce(v_streak.current_streak, 0),
      'freezes', coalesce(v_streak.freezes, 0),
      'xp_this_week', v_xp_week,
      'total_xp', v_total_xp,
      'level', public.level_for_xp(v_total_xp),
      'last_active_date', v_streak.last_active_date,
      'pending_reviews', v_pending
    );
  end loop;

  return v_items;
end;
$$;

revoke all on function public.get_mentor_overview() from public;
grant execute on function public.get_mentor_overview() to authenticated;
