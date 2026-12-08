-- Final Boss — Phase 2 Task 3: Mock Tests & Boss Bonus XP RPC
-- Derived from DATABASE.md, GAMIFICATION.md section 2, and SECURITY.md.
-- Code-only migration; apply after 0009_phase2_final_sprint.sql.

create or replace function public.add_mock_test(
  p_student_id uuid,
  p_title text,
  p_taken_on date,
  p_score_pct numeric,
  p_subject_id uuid default null,
  p_notes text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_prev_score numeric;
  v_boss_bonus int := 0;
  v_got_boss_bonus boolean := false;
  v_base_xp int;
  v_awarded int;
  v_row public.mock_tests%rowtype;
  v_quest_score jsonb;
begin
  if v_uid is null then
    raise exception 'Authentication required.';
  end if;
  if p_student_id is null or not public.is_mentor_of(p_student_id) then
    raise exception 'Not authorized to add mock tests for this student.';
  end if;
  if p_title is null or length(trim(p_title)) < 2 then
    raise exception 'Mock test title is required.';
  end if;
  if p_taken_on is null then
    raise exception 'Test date is required.';
  end if;
  if p_score_pct is null or p_score_pct < 0 or p_score_pct > 100 then
    raise exception 'Score must be between 0 and 100.';
  end if;

  select mt.score_pct
  into v_prev_score
  from public.mock_tests mt
  where mt.student_id = p_student_id
  order by mt.taken_on desc, mt.created_at desc
  limit 1;

  if v_prev_score is not null and p_score_pct > v_prev_score then
    v_boss_bonus := public.cfg_num('mock_test_boss_bonus_xp', 25)::int;
    v_got_boss_bonus := true;
  end if;

  insert into public.mock_tests (
    student_id,
    subject_id,
    title,
    taken_on,
    score_pct,
    notes,
    created_by
  )
  values (
    p_student_id,
    p_subject_id,
    trim(p_title),
    p_taken_on,
    round(p_score_pct, 2),
    nullif(trim(coalesce(p_notes, '')), ''),
    v_uid
  )
  returning * into v_row;

  v_base_xp := round(p_score_pct)::int;
  v_awarded := public.award_xp(
    p_student_id,
    v_base_xp + v_boss_bonus,
    'mock_test',
    'mock_test:' || v_row.id::text,
    'mock_test',
    v_row.id
  );

  v_quest_score := public.get_quest_score(p_student_id);

  return jsonb_build_object(
    'mock_test', jsonb_build_object(
      'id', v_row.id,
      'student_id', v_row.student_id,
      'subject_id', v_row.subject_id,
      'title', v_row.title,
      'taken_on', v_row.taken_on,
      'score_pct', v_row.score_pct,
      'notes', v_row.notes,
      'created_at', v_row.created_at
    ),
    'xp_awarded', v_awarded,
    'boss_bonus', v_got_boss_bonus,
    'quest_score', v_quest_score
  );
end;
$$;

revoke all on function public.add_mock_test(uuid, text, date, numeric, uuid, text) from public;
grant execute on function public.add_mock_test(uuid, text, date, numeric, uuid, text) to authenticated;

-- Reuse get_quest_score inside get_mentor_overview so readiness reflects mock tests.
create or replace function public.get_mentor_overview()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_role text;
  v_student record;
  v_today date;
  v_week_start date;
  v_quest_score int;
  v_xp_week int;
  v_total_xp int;
  v_pending int;
  v_streak public.streaks%rowtype;
  v_items jsonb := '[]'::jsonb;
begin
  if v_uid is null then
    raise exception 'Authentication required.';
  end if;

  select p.role into v_role from public.profiles p where p.id = v_uid;
  if v_role <> 'mentor' then
    raise exception 'Only mentors can view the mentor overview.';
  end if;

  for v_student in
    select p.id, p.display_name, p.nickname, p.avatar_key
    from public.profiles p
    where p.role = 'student'
      and p.mentor_id = v_uid
    order by p.created_at asc
  loop
    perform public.sync_streak(v_student.id);

    v_today := public.local_today(v_student.id);
    v_week_start := date_trunc('week', v_today)::date;

    select * into v_streak
    from public.streaks s
    where s.student_id = v_student.id;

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

    v_quest_score := (public.get_quest_score(v_student.id)->>'total')::int;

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
