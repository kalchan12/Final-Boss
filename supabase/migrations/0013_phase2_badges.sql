-- Final Boss — Phase 2 Task 6: Starter Badges System
-- Derived from DATABASE.md, GAMIFICATION.md section 8, and SECURITY.md.
-- Note: Night Owl is intentionally NOT offered (healthy engagement rule).
-- Code-only migration; apply after 0012_phase2_level_titles.sql.

insert into public.badges (code, title, description) values
  ('first_blood', 'First Blood', 'Complete your first study check-in.'),
  ('streak_7', '7-Day Flame', 'Reach a 7-day study streak.'),
  ('streak_14', '14-Day Flame', 'Reach a 14-day study streak.'),
  ('streak_30', '30-Day Flame', 'Reach a 30-day study streak.'),
  ('photo_pro', 'Photo Pro', 'Get 10 worksheet photos approved.'),
  ('comeback', 'Comeback', 'Rebuild to a 3-day streak after losing a streak.'),
  ('early_bird', 'Early Bird', 'Finish 5 check-ins before 07:00 local time.'),
  ('boss_slayer', 'Boss Slayer', 'Beat your previous mock test score 3 times.')
on conflict (code) do nothing;

create or replace function public.evaluate_badges(p_student uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_tz text;
  v_done_count int := 0;
  v_early_count int := 0;
  v_approved_count int := 0;
  v_streak public.streaks%rowtype;
  v_has_lost_streak boolean := false;
  v_mock_beats int := 0;
  v_prev_score numeric := null;
  v_mock record;
begin
  if p_student is null then
    return;
  end if;

  select coalesce(p.timezone, 'Africa/Addis_Ababa')
  into v_tz
  from public.profiles p
  where p.id = p_student;

  select * into v_streak
  from public.streaks s
  where s.student_id = p_student;

  select
    count(*)::int,
    count(*) filter (where (ci.started_at at time zone v_tz)::time < time '07:00:00')::int
  into v_done_count, v_early_count
  from public.check_ins ci
  where ci.student_id = p_student
    and ci.status = 'done';

  select count(*)::int
  into v_approved_count
  from public.submissions sub
  where sub.student_id = p_student
    and sub.status = 'approved';

  v_has_lost_streak := exists (
    select 1 from public.xp_ledger xl
    where xl.student_id = p_student
      and xl.reason = 'streak_conversion'
  );

  for v_mock in
    select mt.score_pct
    from public.mock_tests mt
    where mt.student_id = p_student
    order by mt.taken_on asc, mt.created_at asc
  loop
    if v_prev_score is not null and v_mock.score_pct > v_prev_score then
      v_mock_beats := v_mock_beats + 1;
    end if;
    v_prev_score := v_mock.score_pct;
  end loop;

  if v_done_count >= 1 then
    insert into public.student_badges (student_id, code)
    values (p_student, 'first_blood') on conflict do nothing;
  end if;
  if coalesce(v_streak.longest_streak, 0) >= 7 then
    insert into public.student_badges (student_id, code)
    values (p_student, 'streak_7') on conflict do nothing;
  end if;
  if coalesce(v_streak.longest_streak, 0) >= 14 then
    insert into public.student_badges (student_id, code)
    values (p_student, 'streak_14') on conflict do nothing;
  end if;
  if coalesce(v_streak.longest_streak, 0) >= 30 then
    insert into public.student_badges (student_id, code)
    values (p_student, 'streak_30') on conflict do nothing;
  end if;
  if v_approved_count >= 10 then
    insert into public.student_badges (student_id, code)
    values (p_student, 'photo_pro') on conflict do nothing;
  end if;
  if v_has_lost_streak and coalesce(v_streak.current_streak, 0) >= 3 then
    insert into public.student_badges (student_id, code)
    values (p_student, 'comeback') on conflict do nothing;
  end if;
  if v_early_count >= 5 then
    insert into public.student_badges (student_id, code)
    values (p_student, 'early_bird') on conflict do nothing;
  end if;
  if v_mock_beats >= 3 then
    insert into public.student_badges (student_id, code)
    values (p_student, 'boss_slayer') on conflict do nothing;
  end if;
end;
$$;

revoke all on function public.evaluate_badges(uuid) from public, anon, authenticated;

-- Hook badge evaluation into award_xp so every XP-awarding server function evaluates badges.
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

  select ss.double_xp_until
  into v_double_until
  from public.student_settings ss
  where ss.student_id = p_student;

  if v_double_until is not null
     and v_double_until > now()
     and p_reason <> 'streak_conversion' then
    v_amount := v_amount * 2;
  end if;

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

  perform public.evaluate_badges(p_student);
  return v_amount;
end;
$$;

revoke all on function public.award_xp(uuid, int, text, text, text, uuid) from public, anon, authenticated;

create or replace function public.get_badges(p_student uuid default null)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_caller uuid := auth.uid();
  v_sid uuid;
begin
  if v_caller is null then
    raise exception 'Authentication required.';
  end if;

  if p_student is null or p_student = v_caller then
    v_sid := v_caller;
  elsif public.is_mentor_of(p_student) then
    v_sid := p_student;
  else
    raise exception 'Not authorized to view badges.';
  end if;

  return coalesce(
    (
      select jsonb_agg(
        jsonb_build_object(
          'code', b.code,
          'title', b.title,
          'description', b.description,
          'earned', sb.earned_at is not null,
          'earned_at', sb.earned_at
        )
        order by (sb.earned_at is not null) desc, b.code asc
      )
      from public.badges b
      left join public.student_badges sb
        on sb.code = b.code and sb.student_id = v_sid
    ),
    '[]'::jsonb
  );
end;
$$;

revoke all on function public.get_badges(uuid) from public;
grant execute on function public.get_badges(uuid) to authenticated;
