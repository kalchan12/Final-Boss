-- Final Boss — Phase 2 Task 7: Weekly Prizes RPCs & Leaderboard Banner
-- Derived from DATABASE.md, GAMIFICATION.md section 6 & 10, and SECURITY.md.
-- Code-only migration; apply after 0013_phase2_badges.sql.

create or replace function public.set_weekly_prize(
  p_title text,
  p_week_start date default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_role text;
  v_week date;
  v_row public.prizes%rowtype;
begin
  if v_uid is null then
    raise exception 'Authentication required.';
  end if;

  select p.role into v_role from public.profiles p where p.id = v_uid;
  if v_role <> 'mentor' then
    raise exception 'Only mentors can set weekly prizes.';
  end if;

  if p_title is null or length(trim(p_title)) < 2 then
    raise exception 'Prize title must be at least 2 characters.';
  end if;

  v_week := coalesce(
    p_week_start,
    date_trunc('week', (now() at time zone 'Africa/Addis_Ababa')::date)::date
  );

  insert into public.prizes (mentor_id, week_start, title)
  values (v_uid, v_week, trim(p_title))
  on conflict (mentor_id, week_start)
  do update set title = excluded.title
  returning * into v_row;

  return jsonb_build_object(
    'id', v_row.id,
    'week_start', v_row.week_start,
    'title', v_row.title,
    'winner_id', v_row.winner_id,
    'awarded_at', v_row.awarded_at
  );
end;
$$;

revoke all on function public.set_weekly_prize(text, date) from public;
grant execute on function public.set_weekly_prize(text, date) to authenticated;

create or replace function public.award_weekly_prize(
  p_winner_id uuid,
  p_week_start date default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_week date;
  v_row public.prizes%rowtype;
  v_winner_nickname text;
begin
  if v_uid is null then
    raise exception 'Authentication required.';
  end if;

  if p_winner_id is null or not public.is_mentor_of(p_winner_id) then
    raise exception 'Not authorized to award prize to this student.';
  end if;

  v_week := coalesce(
    p_week_start,
    date_trunc('week', (now() at time zone 'Africa/Addis_Ababa')::date)::date
  );

  select p.nickname into v_winner_nickname
  from public.profiles p where p.id = p_winner_id;

  insert into public.prizes (mentor_id, week_start, title, winner_id, awarded_at)
  values (v_uid, v_week, 'Weekly Champion Prize', p_winner_id, now())
  on conflict (mentor_id, week_start)
  do update set winner_id = p_winner_id, awarded_at = now()
  returning * into v_row;

  return jsonb_build_object(
    'id', v_row.id,
    'week_start', v_row.week_start,
    'title', v_row.title,
    'winner_id', v_row.winner_id,
    'winner_nickname', v_winner_nickname,
    'awarded_at', v_row.awarded_at
  );
end;
$$;

revoke all on function public.award_weekly_prize(uuid, date) from public;
grant execute on function public.award_weekly_prize(uuid, date) to authenticated;

-- Update get_leaderboard to include current week's prize + winner info (nickname only).
create or replace function public.get_leaderboard(p_period text default 'week')
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_caller public.profiles%rowtype;
  v_mentor_id uuid;
  v_addis_today date;
  v_week_start date;
  v_week_end date;
  v_entries jsonb;
  v_prize jsonb;
begin
  if v_uid is null then
    raise exception 'Authentication required.';
  end if;
  if p_period not in ('week', 'all') then
    raise exception 'Invalid leaderboard period.';
  end if;

  select * into v_caller from public.profiles p where p.id = v_uid;
  if not found then
    raise exception 'Profile not found.';
  end if;

  v_mentor_id := case
    when v_caller.role = 'mentor' then v_caller.id
    else v_caller.mentor_id
  end;

  v_addis_today := (now() at time zone 'Africa/Addis_Ababa')::date;
  v_week_start := date_trunc('week', v_addis_today)::date;
  v_week_end := v_week_start + 6;

  select jsonb_build_object(
    'title', pr.title,
    'week_start', pr.week_start,
    'winner_nickname', wp.nickname,
    'awarded_at', pr.awarded_at
  )
  into v_prize
  from public.prizes pr
  left join public.profiles wp on wp.id = pr.winner_id
  where pr.mentor_id = v_mentor_id
    and pr.week_start = v_week_start
  limit 1;

  with student_stats as (
    select
      p.id as student_id,
      p.nickname,
      p.avatar_key,
      coalesce((
        select sum(xl.amount)::int
        from public.xp_ledger xl
        where xl.student_id = p.id
          and (p_period = 'all' or xl.local_day >= v_week_start)
      ), 0) as period_xp,
      coalesce((
        select sum(xl.amount)::int
        from public.xp_ledger xl
        where xl.student_id = p.id
      ), 0) as total_xp,
      coalesce((
        select count(*)::int
        from public.submissions sub
        where sub.student_id = p.id
          and sub.status = 'approved'
          and (sub.reviewed_at at time zone 'Africa/Addis_Ababa')::date >= v_week_start
      ), 0) as verified_week,
      coalesce(st.current_streak, 0) as streak,
      coalesce(st.longest_streak, 0) as longest_streak
    from public.profiles p
    left join public.streaks st on st.student_id = p.id
    where p.role = 'student'
      and p.mentor_id = v_mentor_id
  ),
  ranked as (
    select
      ss.*,
      public.level_for_xp(ss.total_xp) as level,
      row_number() over (
        order by
          ss.period_xp desc,
          ss.verified_week desc,
          ss.streak desc,
          ss.nickname asc
      )::int as rank
    from student_stats ss
  )
  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'student_id', r.student_id,
        'nickname', r.nickname,
        'avatar_key', r.avatar_key,
        'xp', r.period_xp,
        'total_xp', r.total_xp,
        'level', r.level,
        'streak', r.streak,
        'longest_streak', r.longest_streak,
        'verified_week', r.verified_week,
        'rank', r.rank,
        'is_me', (r.student_id = v_uid)
      )
      order by r.rank asc
    ),
    '[]'::jsonb
  )
  into v_entries
  from ranked r;

  return jsonb_build_object(
    'period', p_period,
    'week_start', v_week_start,
    'week_end', v_week_end,
    'prize', v_prize,
    'entries', v_entries
  );
end;
$$;

revoke all on function public.get_leaderboard(text) from public;
grant execute on function public.get_leaderboard(text) to authenticated;
