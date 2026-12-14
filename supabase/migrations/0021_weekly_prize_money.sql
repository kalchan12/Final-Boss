-- Final Boss — Weekly Money Prize (reward_amount_etb) + Home HUD visibility
-- Derived from PLAN.md, GAMIFICATION.md §6 & §10, and SECURITY.md.
-- Code-only migration; apply after 0020_phase8_mentor_controls.sql.

alter table public.prizes
  add column if not exists reward_amount_etb int not null default 0
  check (reward_amount_etb >= 0);

drop function if exists public.set_weekly_prize(text, date);

create or replace function public.set_weekly_prize(
  p_title text,
  p_week_start date default null,
  p_reward_amount_etb int default 0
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
  v_amount int;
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

  v_amount := greatest(0, coalesce(p_reward_amount_etb, 0));
  v_week := coalesce(
    p_week_start,
    date_trunc('week', (now() at time zone 'Africa/Addis_Ababa')::date)::date
  );

  insert into public.prizes (mentor_id, week_start, title, reward_amount_etb)
  values (v_uid, v_week, trim(p_title), v_amount)
  on conflict (mentor_id, week_start)
  do update set
    title = excluded.title,
    reward_amount_etb = excluded.reward_amount_etb
  returning * into v_row;

  return jsonb_build_object(
    'id', v_row.id,
    'week_start', v_row.week_start,
    'title', v_row.title,
    'reward_amount_etb', v_row.reward_amount_etb,
    'winner_id', v_row.winner_id,
    'awarded_at', v_row.awarded_at
  );
end;
$$;

revoke all on function public.set_weekly_prize(text, date, int) from public;
grant execute on function public.set_weekly_prize(text, date, int) to authenticated;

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
    'reward_amount_etb', v_row.reward_amount_etb,
    'winner_id', v_row.winner_id,
    'winner_nickname', v_winner_nickname,
    'awarded_at', v_row.awarded_at
  );
end;
$$;

revoke all on function public.award_weekly_prize(uuid, date) from public;
grant execute on function public.award_weekly_prize(uuid, date) to authenticated;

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
    'reward_amount_etb', coalesce(pr.reward_amount_etb, 0),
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
      'reward_amount_etb', 0,
      'winner_id', null,
      'winner_nickname', null,
      'awarded_at', null
    )
  );
end;
$$;

revoke all on function public.get_weekly_prize_status() from public;
grant execute on function public.get_weekly_prize_status() to authenticated;

-- Include reward_amount_etb in get_leaderboard prize payload.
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
    'reward_amount_etb', coalesce(pr.reward_amount_etb, 0),
    'week_start', pr.week_start,
    'week_end', v_week_end,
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

-- Include weekly_prize (with money pot + winner) directly in get_home_summary so Home shows it too.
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
  v_week_end date;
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
  v_weekly_prize jsonb;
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
  v_week_end := v_week_start + 6;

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

  select jsonb_build_object(
    'title', pr.title,
    'reward_amount_etb', coalesce(pr.reward_amount_etb, 0),
    'week_start', pr.week_start,
    'week_end', v_week_end,
    'winner_nickname', wp.nickname,
    'awarded_at', pr.awarded_at
  )
  into v_weekly_prize
  from public.prizes pr
  left join public.profiles wp on wp.id = pr.winner_id
  where pr.mentor_id = v_profile.mentor_id
    and pr.week_start = v_week_start
  limit 1;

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
    'weekly_approved_submissions', coalesce(v_weekly_approved, 0),
    'weekly_prize', v_weekly_prize
  );
end;
$$;

revoke all on function public.get_home_summary() from public;
grant execute on function public.get_home_summary() to authenticated;
