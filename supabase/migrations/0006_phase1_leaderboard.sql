-- Final Boss — Phase 1 Arena Leaderboard RPC
-- Derived from DATABASE.md, GAMIFICATION.md, and SECURITY.md.
-- Privacy: returns nickname + avatar_key only (never display_name or email).
-- Code-only migration; apply after 0005_phase1_review_submission.sql.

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
begin
  if v_uid is null then
    raise exception 'Authentication required.';
  end if;
  if p_period not in ('week', 'all') then
    raise exception 'Invalid leaderboard period.';
  end if;

  select *
  into v_caller
  from public.profiles p
  where p.id = v_uid;

  if not found then
    raise exception 'Profile not found.';
  end if;

  v_mentor_id := case
    when v_caller.role = 'mentor' then v_caller.id
    else v_caller.mentor_id
  end;

  v_addis_today := (now() at time zone 'Africa/Addis_Ababa')::date;
  v_week_start := date_trunc('week', v_addis_today)::date; -- Monday
  v_week_end := v_week_start + 6;                          -- Sunday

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
    'entries', v_entries
  );
end;
$$;

revoke all on function public.get_leaderboard(text) from public;
grant execute on function public.get_leaderboard(text) to authenticated;
