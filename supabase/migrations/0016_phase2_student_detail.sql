-- Final Boss — Phase 2 Task 10: Mentor Student Detail RPCs
-- Derived from DATABASE.md, DESIGN.md section 5, and SECURITY.md.
-- Code-only migration; apply after 0015_phase2_double_xp.sql.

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
      'baseline_readiness', coalesce(v_settings.baseline_readiness, 0)
    )
  );
end;
$$;

revoke all on function public.get_student_detail(uuid) from public;
grant execute on function public.get_student_detail(uuid) to authenticated;

create or replace function public.update_student_settings(
  p_student_id uuid,
  p_exam_date date default null,
  p_weekly_submission_target int default 3,
  p_baseline_readiness numeric default 0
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
begin
  if v_uid is null then
    raise exception 'Authentication required.';
  end if;
  if p_student_id is null or not public.is_mentor_of(p_student_id) then
    raise exception 'Not authorized to edit this student''s settings.';
  end if;

  v_target := greatest(1, least(coalesce(p_weekly_submission_target, 3), 14));
  v_baseline := greatest(0, least(coalesce(p_baseline_readiness, 0), 100));

  update public.student_settings
  set exam_date = p_exam_date,
      weekly_submission_target = v_target,
      baseline_readiness = round(v_baseline, 2)
  where student_id = p_student_id;

  return jsonb_build_object(
    'exam_date', p_exam_date,
    'weekly_submission_target', v_target,
    'baseline_readiness', round(v_baseline, 2)
  );
end;
$$;

revoke all on function public.update_student_settings(uuid, date, int, numeric) from public;
grant execute on function public.update_student_settings(uuid, date, int, numeric) to authenticated;
