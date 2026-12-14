-- Final Boss — Phase 8: Mentor Controls (Final Exam Lock, Weekly Prize Status, Cascade Delete Fix)
-- Derived from DATABASE.md, GAMIFICATION.md section 7 & 10, and SECURITY.md section 2 & 8.
-- Code-only migration; apply after 0019_phase7_xp_history_and_weekly_progress.sql.

-- Allow deleting a student who previously won a weekly prize (sets winner_id to null).
alter table public.prizes
  drop constraint if exists prizes_winner_id_fkey,
  add constraint prizes_winner_id_fkey
    foreign key (winner_id) references public.profiles(id) on delete set null;

-- Extend get_student_detail to include final_exam_score in settings.
create or replace function public.get_student_detail(p_student_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_today date;
  v_adherence jsonb;
  v_xp_history jsonb;
  v_upcoming jsonb;
  v_settings public.student_settings%rowtype;
begin
  if v_uid is null then
    raise exception 'Authentication required.';
  end if;
  if p_student_id is null or not public.is_mentor_of(p_student_id) then
    raise exception 'Not authorized to view this student detail.';
  end if;

  v_today := public.local_today(p_student_id);

  select * into v_settings
  from public.student_settings ss
  where ss.student_id = p_student_id;

  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'date', d::date,
        'planned', (
          select count(*)::int from public.study_blocks sb
          where sb.student_id = p_student_id and sb.planned_date = d::date
        ),
        'done', (
          select count(*)::int
          from public.study_blocks sb
          join public.check_ins ci on ci.block_id = sb.id and ci.status = 'done'
          where sb.student_id = p_student_id and sb.planned_date = d::date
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
        'amount', x.amount,
        'reason', x.reason,
        'local_day', x.local_day
      )
      order by x.created_at desc
    ),
    '[]'::jsonb
  )
  into v_xp_history
  from (
    select xl.amount, xl.reason, xl.local_day, xl.created_at
    from public.xp_ledger xl
    where xl.student_id = p_student_id
    order by xl.created_at desc
    limit 20
  ) x;

  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'id', u.id,
        'title', u.title,
        'planned_date', u.planned_date,
        'start_time', u.start_time,
        'duration_min', u.duration_min
      )
      order by u.planned_date asc, u.start_time asc
    ),
    '[]'::jsonb
  )
  into v_upcoming
  from (
    select sb.id, sb.title, sb.planned_date, sb.start_time, sb.duration_min
    from public.study_blocks sb
    where sb.student_id = p_student_id
      and sb.planned_date >= v_today
    order by sb.planned_date asc, sb.start_time asc
    limit 10
  ) u;

  return jsonb_build_object(
    'adherence_14d', v_adherence,
    'xp_history', v_xp_history,
    'upcoming_blocks', v_upcoming,
    'settings', jsonb_build_object(
      'exam_date', v_settings.exam_date,
      'weekly_submission_target', coalesce(v_settings.weekly_submission_target, 3),
      'baseline_readiness', coalesce(v_settings.baseline_readiness, 0),
      'final_exam_score', v_settings.final_exam_score
    )
  );
end;
$$;

revoke all on function public.get_student_detail(uuid) from public;
grant execute on function public.get_student_detail(uuid) to authenticated;

-- Replace 4-arg update_student_settings with 5-arg version supporting optional final_exam_score.
drop function if exists public.update_student_settings(uuid, date, int, numeric);

create or replace function public.update_student_settings(
  p_student_id uuid,
  p_exam_date date default null,
  p_weekly_submission_target int default 3,
  p_baseline_readiness numeric default 0,
  p_final_exam_score numeric default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_target int;
  v_baseline numeric;
  v_final numeric;
begin
  if v_uid is null then
    raise exception 'Authentication required.';
  end if;
  if p_student_id is null or not public.is_mentor_of(p_student_id) then
    raise exception 'Not authorized to edit this student''s settings.';
  end if;

  v_target := greatest(1, least(coalesce(p_weekly_submission_target, 3), 14));
  v_baseline := round(greatest(0, least(coalesce(p_baseline_readiness, 0), 100)), 2);
  v_final := case
    when p_final_exam_score is null then null
    else round(greatest(0, least(p_final_exam_score, 100)), 2)
  end;

  update public.student_settings
  set exam_date = p_exam_date,
      weekly_submission_target = v_target,
      baseline_readiness = v_baseline,
      final_exam_score = v_final
  where student_id = p_student_id;

  return jsonb_build_object(
    'exam_date', p_exam_date,
    'weekly_submission_target', v_target,
    'baseline_readiness', v_baseline,
    'final_exam_score', v_final
  );
end;
$$;

revoke all on function public.update_student_settings(uuid, date, int, numeric, numeric) from public;
grant execute on function public.update_student_settings(uuid, date, int, numeric, numeric) to authenticated;

-- Allows MentorSettingsScreen to load the current week's prize title and winner.
create or replace function public.get_weekly_prize_status()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_role text;
  v_week date;
  v_result jsonb;
begin
  if v_uid is null then
    raise exception 'Authentication required.';
  end if;

  select p.role into v_role from public.profiles p where p.id = v_uid;
  if v_role <> 'mentor' then
    raise exception 'Only mentors can view weekly prize status.';
  end if;

  v_week := date_trunc('week', (now() at time zone 'Africa/Addis_Ababa')::date)::date;

  select jsonb_build_object(
    'id', pr.id,
    'week_start', pr.week_start,
    'title', pr.title,
    'winner_id', pr.winner_id,
    'winner_nickname', wp.nickname,
    'awarded_at', pr.awarded_at
  )
  into v_result
  from public.prizes pr
  left join public.profiles wp on wp.id = pr.winner_id
  where pr.mentor_id = v_uid
    and pr.week_start = v_week
  limit 1;

  return coalesce(
    v_result,
    jsonb_build_object(
      'week_start', v_week,
      'title', null,
      'winner_id', null,
      'winner_nickname', null,
      'awarded_at', null
    )
  );
end;
$$;

revoke all on function public.get_weekly_prize_status() from public;
grant execute on function public.get_weekly_prize_status() to authenticated;
