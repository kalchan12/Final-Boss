-- Final Boss — Phase 2 Task 4: Daily Quests (3) & Mystery Chest
-- Derived from DATABASE.md, GAMIFICATION.md section 5, and SECURITY.md.
-- Code-only migration; apply after 0010_phase2_mock_tests.sql.

create or replace function public.sync_daily_quests(p_student uuid)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_tz text;
  v_today date;
  v_planned_today int := 0;
  v_done_today int := 0;
  v_planned_tomorrow int := 0;
  v_submitted_today int := 0;
  v_approved_today int := 0;
  v_q1_xp int;
  v_q2_xp int;
  v_q3_xp int;
  v_q public.daily_quests%rowtype;
  v_quests jsonb;
begin
  if p_student is null then
    return '[]'::jsonb;
  end if;

  select coalesce(p.timezone, 'Africa/Addis_Ababa')
  into v_tz
  from public.profiles p
  where p.id = p_student;

  v_today := (now() at time zone coalesce(v_tz, 'Africa/Addis_Ababa'))::date;

  v_q1_xp := public.cfg_num('quest_first_block_xp', 10)::int;
  v_q2_xp := public.cfg_num('quest_submit_one_xp', 10)::int;
  v_q3_xp := public.cfg_num('quest_finish_all_xp', 15)::int;

  select count(*)::int
  into v_planned_today
  from public.study_blocks sb
  where sb.student_id = p_student
    and sb.planned_date = v_today;

  select count(*)::int
  into v_done_today
  from public.study_blocks sb
  join public.check_ins ci on ci.block_id = sb.id and ci.status = 'done'
  where sb.student_id = p_student
    and sb.planned_date = v_today;

  select count(*)::int
  into v_planned_tomorrow
  from public.study_blocks sb
  where sb.student_id = p_student
    and sb.planned_date = v_today + 1;

  select count(*)::int
  into v_submitted_today
  from public.submissions sub
  where sub.student_id = p_student
    and (sub.created_at at time zone v_tz)::date = v_today;

  select count(*)::int
  into v_approved_today
  from public.submissions sub
  where sub.student_id = p_student
    and sub.status = 'approved'
    and (sub.reviewed_at at time zone v_tz)::date = v_today;

  -- Lazily create the 3 daily quests for today.
  insert into public.daily_quests (student_id, quest_date, kind, target, progress, xp)
  values
    (p_student, v_today, 'first_block', 1, 0, v_q1_xp),
    (p_student, v_today, 'submit_one', 1, 0, v_q2_xp),
    (p_student, v_today, 'finish_all_blocks', greatest(v_planned_today, 1), 0, v_q3_xp)
  on conflict (student_id, quest_date, kind) do nothing;

  -- 1. Warm-up: complete first block today
  select * into v_q
  from public.daily_quests dq
  where dq.student_id = p_student and dq.quest_date = v_today and dq.kind = 'first_block'
  for update;

  if v_q.completed_at is null then
    update public.daily_quests
    set progress = least(v_done_today, 1),
        completed_at = case when v_done_today >= 1 then now() else null end
    where id = v_q.id;

    if v_done_today >= 1 then
      perform public.award_xp(
        p_student, v_q.xp, 'quest',
        'quest:' || v_today::text || ':first_block', 'daily_quest', v_q.id
      );
    end if;
  end if;

  -- 2. Proof of work: progress on submit, XP only when approved
  select * into v_q
  from public.daily_quests dq
  where dq.student_id = p_student and dq.quest_date = v_today and dq.kind = 'submit_one'
  for update;

  if v_q.completed_at is null then
    update public.daily_quests
    set progress = least(greatest(v_submitted_today, v_approved_today), 1),
        completed_at = case when v_approved_today >= 1 then now() else null end
    where id = v_q.id;

    if v_approved_today >= 1 then
      perform public.award_xp(
        p_student, v_q.xp, 'quest',
        'quest:' || v_today::text || ':submit_one', 'daily_quest', v_q.id
      );
    end if;
  end if;

  -- 3. Full house (or Plan tomorrow if nothing is planned today)
  select * into v_q
  from public.daily_quests dq
  where dq.student_id = p_student and dq.quest_date = v_today and dq.kind = 'finish_all_blocks'
  for update;

  if v_q.completed_at is null then
    if v_planned_today > 0 then
      update public.daily_quests
      set target = v_planned_today,
          progress = least(v_done_today, v_planned_today),
          completed_at = case when v_done_today >= v_planned_today then now() else null end
      where id = v_q.id;

      if v_done_today >= v_planned_today then
        perform public.award_xp(
          p_student, v_q.xp, 'quest',
          'quest:' || v_today::text || ':finish_all_blocks', 'daily_quest', v_q.id
        );
      end if;
    else
      update public.daily_quests
      set target = 1,
          progress = least(v_planned_tomorrow, 1),
          completed_at = case when v_planned_tomorrow >= 1 then now() else null end
      where id = v_q.id;

      if v_planned_tomorrow >= 1 then
        perform public.award_xp(
          p_student, v_q.xp, 'quest',
          'quest:' || v_today::text || ':finish_all_blocks', 'daily_quest', v_q.id
        );
      end if;
    end if;
  end if;

  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'id', dq.id,
        'kind', dq.kind,
        'target', dq.target,
        'progress', dq.progress,
        'xp', dq.xp,
        'completed', dq.completed_at is not null,
        'plan_tomorrow_mode', (dq.kind = 'finish_all_blocks' and v_planned_today = 0)
      )
      order by case dq.kind
        when 'first_block' then 1
        when 'submit_one' then 2
        else 3
      end
    ),
    '[]'::jsonb
  )
  into v_quests
  from public.daily_quests dq
  where dq.student_id = p_student
    and dq.quest_date = v_today;

  return v_quests;
end;
$$;

revoke all on function public.sync_daily_quests(uuid) from public, anon, authenticated;

create or replace function public.open_daily_chest()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_today date;
  v_completed_count int;
  v_min_xp int;
  v_max_xp int;
  v_roll int;
  v_awarded int;
  v_xp_before int;
  v_xp_after int;
  v_level_before int;
  v_level_after int;
begin
  if v_uid is null then
    raise exception 'Authentication required.';
  end if;

  perform public.sync_daily_quests(v_uid);
  v_today := public.local_today(v_uid);

  select count(*)::int
  into v_completed_count
  from public.daily_quests dq
  where dq.student_id = v_uid
    and dq.quest_date = v_today
    and dq.completed_at is not null;

  if v_completed_count < 3 then
    raise exception 'Complete all 3 daily quests to unlock the chest.';
  end if;

  if exists (
    select 1 from public.xp_ledger xl
    where xl.student_id = v_uid
      and xl.dedupe_key = 'chest:' || v_today::text
  ) then
    raise exception 'Today''s mystery chest is already opened.';
  end if;

  select coalesce(sum(xl.amount), 0)::int into v_xp_before
  from public.xp_ledger xl where xl.student_id = v_uid;
  v_level_before := public.level_for_xp(v_xp_before);

  v_min_xp := public.cfg_num('chest_min_xp', 5)::int;
  v_max_xp := public.cfg_num('chest_max_xp', 25)::int;
  v_roll := floor(random() * (v_max_xp - v_min_xp + 1))::int + v_min_xp;

  v_awarded := public.award_xp(
    v_uid,
    v_roll,
    'chest',
    'chest:' || v_today::text,
    'daily_quest',
    null
  );

  select coalesce(sum(xl.amount), 0)::int into v_xp_after
  from public.xp_ledger xl where xl.student_id = v_uid;
  v_level_after := public.level_for_xp(v_xp_after);

  return jsonb_build_object(
    'xp_gained', v_awarded,
    'total_xp', v_xp_after,
    'level', v_level_after,
    'level_up', v_level_after > v_level_before
  );
end;
$$;

revoke all on function public.open_daily_chest() from public;
grant execute on function public.open_daily_chest() to authenticated;

-- Update get_home_summary to include daily_quests, chest_ready, chest_opened.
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
  v_total_xp int;
  v_level int;
  v_level_start_xp int;
  v_next_level_xp int;
  v_streak public.streaks%rowtype;
  v_exam_date date;
  v_days_until_exam int;
  v_sprint_days int;
  v_is_final_sprint boolean := false;
  v_daily_target int;
  v_today_done int := 0;
  v_completed_quests int := 0;
  v_chest_opened boolean := false;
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

  select coalesce(sum(xl.amount), 0)::int
  into v_total_xp
  from public.xp_ledger xl
  where xl.student_id = v_uid;

  v_level := public.level_for_xp(v_total_xp);
  v_level_start_xp := public.xp_for_level(v_level);
  v_next_level_xp := public.xp_for_level(v_level + 1);

  select * into v_streak from public.streaks s where s.student_id = v_uid;
  select ss.exam_date into v_exam_date from public.student_settings ss where ss.student_id = v_uid;

  v_sprint_days := public.cfg_num('final_sprint_days', 14)::int;
  v_daily_target := public.cfg_num('checkin_max_blocks_per_day', 3)::int;

  if v_exam_date is not null then
    v_days_until_exam := greatest((v_exam_date - v_today), 0);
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
    'streak_sync', v_sync,
    'today_blocks', v_blocks,
    'daily_quests', v_quests,
    'chest_ready', (v_completed_quests >= 3 and not v_chest_opened),
    'chest_opened', v_chest_opened
  );
end;
$$;

revoke all on function public.get_home_summary() from public;
grant execute on function public.get_home_summary() to authenticated;
