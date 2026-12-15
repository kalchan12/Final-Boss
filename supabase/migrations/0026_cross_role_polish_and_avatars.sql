-- Final Boss — Cross-Role Avatar Visibility, Parent Re-Link Recovery & Mentor Context
-- 1. Allows cohort peers (same mentor) to read avatars in private bucket 'avatars'.
-- 2. Surfaces avatar_path in get_home_summary, get_leaderboard, get_mentor_overview, and get_parent_overview.
-- 3. Adds mentor_display_name/mentor_nickname and clean linked: false recovery in get_parent_overview.
-- 4. Adds link_parent_to_student(p_student_nickname) RPC for parent link/re-link recovery.
-- Code-only migration; apply after 0025_multi_role_registration_and_parent.sql.

drop policy if exists "avatars_select_authorized" on storage.objects;
create policy "avatars_select_authorized"
  on storage.objects
  for select
  to authenticated
  using (
    bucket_id = 'avatars'
    and (
      (storage.foldername(name))[1] = auth.uid()::text
      or exists (
        select 1
        from public.profiles owner_p
        where owner_p.id::text = (storage.foldername(name))[1]
          and (
            -- Mentor of student
            owner_p.mentor_id = auth.uid()
            -- Parent of student
            or exists (
              select 1
              from public.profiles caller_p
              where caller_p.id = auth.uid()
                and (
                  (caller_p.role = 'parent' and caller_p.linked_student_id = owner_p.id)
                  -- Peers sharing the same mentor (for Arena)
                  or (caller_p.role = 'student' and caller_p.mentor_id is not null and caller_p.mentor_id = owner_p.mentor_id)
                  -- Student/Parent viewing their mentor's avatar
                  or (owner_p.role = 'mentor' and caller_p.mentor_id = owner_p.id)
                )
            )
          )
      )
    )
  );

create or replace function public.link_parent_to_student(p_student_nickname text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_caller public.profiles%rowtype;
  v_student_id uuid;
  v_nick text := trim(coalesce(p_student_nickname, ''));
  v_updated public.profiles%rowtype;
begin
  if v_uid is null then
    raise exception 'Authentication required.';
  end if;

  select * into v_caller from public.profiles p where p.id = v_uid;
  if not found or v_caller.role <> 'parent' then
    raise exception 'Only parents can link a student account.';
  end if;

  if length(v_nick) < 2 then
    raise exception 'Enter your student''s Arena nickname.';
  end if;

  select p.id
  into v_student_id
  from public.profiles p
  where p.role = 'student'
    and lower(p.nickname) = lower(v_nick)
  limit 1;

  if v_student_id is null then
    raise exception 'No student found with that nickname.';
  end if;

  update public.profiles
  set linked_student_id = v_student_id
  where id = v_uid
  returning * into v_updated;

  return jsonb_build_object(
    'id', v_updated.id,
    'role', v_updated.role,
    'display_name', v_updated.display_name,
    'nickname', v_updated.nickname,
    'avatar_key', v_updated.avatar_key,
    'avatar_path', v_updated.avatar_path,
    'mentor_id', v_updated.mentor_id,
    'linked_student_id', v_updated.linked_student_id,
    'timezone', v_updated.timezone
  );
end;
$$;

revoke all on function public.link_parent_to_student(text) from public;
grant execute on function public.link_parent_to_student(text) to authenticated;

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
        'xp_awarded', coalesce(ci.xp_awarded, 0),
        'actual_minutes', (coalesce(ci.actual_seconds, 0) / 60)::int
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
    'avatar_path', v_profile.avatar_path,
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
      p.avatar_path,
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
        'avatar_path', r.avatar_path,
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
    select p.id, p.display_name, p.nickname, p.avatar_key, p.avatar_path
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
      'avatar_path', v_student.avatar_path,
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

create or replace function public.get_parent_overview()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_parent public.profiles%rowtype;
  v_student public.profiles%rowtype;
  v_mentor public.profiles%rowtype;
  v_settings public.student_settings%rowtype;
  v_streak public.streaks%rowtype;
  v_today date;
  v_week_start date;
  v_total_xp int := 0;
  v_level int := 1;
  v_level_start_xp int := 0;
  v_next_level_xp int := 50;
  v_days_until_exam int;
  v_is_final_sprint boolean := false;
  v_today_planned int := 0;
  v_today_done int := 0;
  v_weekly_approved int := 0;
  v_quest_score jsonb;
  v_adherence jsonb;
  v_mocks jsonb;
begin
  if v_uid is null then
    raise exception 'Authentication required.';
  end if;

  select * into v_parent from public.profiles p where p.id = v_uid;
  if not found or v_parent.role <> 'parent' then
    raise exception 'Only parents can view the parent overview.';
  end if;

  if v_parent.linked_student_id is null then
    return jsonb_build_object('linked', false);
  end if;

  select * into v_student
  from public.profiles p
  where p.id = v_parent.linked_student_id
    and p.role = 'student';

  if not found then
    return jsonb_build_object('linked', false);
  end if;

  if v_student.mentor_id is not null then
    select * into v_mentor from public.profiles p where p.id = v_student.mentor_id;
  end if;

  v_today := (now() at time zone coalesce(nullif(v_student.timezone, ''), 'Africa/Addis_Ababa'))::date;
  v_week_start := date_trunc('week', v_today)::date;

  select * into v_settings from public.student_settings ss where ss.student_id = v_student.id;
  select * into v_streak from public.streaks st where st.student_id = v_student.id;

  select coalesce(sum(xl.amount), 0)::int
  into v_total_xp
  from public.xp_ledger xl
  where xl.student_id = v_student.id;

  v_level := public.level_for_xp(v_total_xp);
  v_level_start_xp := public.xp_for_level(v_level);
  v_next_level_xp := public.xp_for_level(v_level + 1);

  if v_settings.exam_date is not null then
    v_days_until_exam := greatest((v_settings.exam_date - v_today), 0);
    v_is_final_sprint := v_days_until_exam <= public.cfg_num('final_sprint_days', 14)::int;
  end if;

  select
    count(*)::int,
    count(*) filter (where ci.status = 'done')::int
  into v_today_planned, v_today_done
  from public.study_blocks sb
  left join public.check_ins ci on ci.block_id = sb.id
  where sb.student_id = v_student.id
    and sb.planned_date = v_today;

  select count(*)::int
  into v_weekly_approved
  from public.submissions sub
  where sub.student_id = v_student.id
    and sub.status = 'approved'
    and (sub.reviewed_at at time zone coalesce(nullif(v_student.timezone, ''), 'Africa/Addis_Ababa'))::date >= v_week_start;

  v_quest_score := public.get_quest_score(v_student.id);

  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'date', d::date,
        'planned', (
          select count(*)::int from public.study_blocks sb
          where sb.student_id = v_student.id and sb.planned_date = d::date
        ),
        'done', (
          select count(*)::int
          from public.study_blocks sb
          join public.check_ins ci on ci.block_id = sb.id and ci.status = 'done'
          where sb.student_id = v_student.id and sb.planned_date = d::date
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
        'id', m.id,
        'student_id', m.student_id,
        'title', m.title,
        'taken_on', m.taken_on,
        'score_pct', m.score_pct,
        'subject_id', m.subject_id,
        'subject_name', m.subject_name
      )
      order by m.taken_on desc
    ),
    '[]'::jsonb
  )
  into v_mocks
  from (
    select
      mt.id,
      mt.student_id,
      mt.title,
      mt.taken_on,
      mt.score_pct,
      mt.subject_id,
      sub.name as subject_name
    from public.mock_tests mt
    left join public.subjects sub on sub.id = mt.subject_id
    where mt.student_id = v_student.id
    order by mt.taken_on desc, mt.created_at desc
    limit 6
  ) m;

  return jsonb_build_object(
    'linked', true,
    'student_id', v_student.id,
    'student_display_name', v_student.display_name,
    'student_nickname', v_student.nickname,
    'avatar_key', v_student.avatar_key,
    'avatar_path', v_student.avatar_path,
    'mentor_display_name', v_mentor.display_name,
    'mentor_nickname', v_mentor.nickname,
    'total_xp', v_total_xp,
    'level', v_level,
    'level_start_xp', v_level_start_xp,
    'next_level_xp', v_next_level_xp,
    'streak', coalesce(v_streak.current_streak, 0),
    'longest_streak', coalesce(v_streak.longest_streak, 0),
    'freezes', coalesce(v_streak.freezes, 0),
    'days_until_exam', v_days_until_exam,
    'is_final_sprint', v_is_final_sprint,
    'today_planned_blocks', v_today_planned,
    'today_done_blocks', v_today_done,
    'weekly_submission_target', greatest(1, coalesce(v_settings.weekly_submission_target, 3)),
    'weekly_approved_submissions', v_weekly_approved,
    'quest_score', v_quest_score,
    'adherence_last_14', v_adherence,
    'recent_mock_tests', v_mocks
  );
end;
$$;

revoke all on function public.get_parent_overview() from public;
grant execute on function public.get_parent_overview() to authenticated;
