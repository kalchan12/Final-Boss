-- Final Boss — Phase 1 SQL Verification Tests
-- Covers: level_for_xp, RLS isolation, client write blocks, XP dedupe & cap,
--         streak freezes & conversion XP, check-in window & 80% rule, duplicate image_hash.
-- Code-only test script: run inside a transaction in Supabase SQL Editor or `psql`
-- after applying migrations 0001..0007. Everything rolls back at the end.

begin;

do $$
declare
  v_mentor1 uuid := gen_random_uuid();
  v_mentor2 uuid := gen_random_uuid();
  v_stu_a uuid := gen_random_uuid();
  v_stu_b uuid := gen_random_uuid();
  v_today date;
  v_block_today uuid := gen_random_uuid();
  v_block_early uuid := gen_random_uuid();
  v_sub_a uuid;
  v_sync jsonb;
  v_res jsonb;
  v_xp int;
  v_count int;
begin
  -- 1. Level math assertions
  assert public.level_for_xp(0) = 1, '0 XP should be level 1';
  assert public.level_for_xp(50) = 2, '50 XP should be level 2';
  assert public.level_for_xp(200) = 3, '200 XP should be level 3';
  assert public.level_for_xp(450) = 4, '450 XP should be level 4';
  assert public.level_for_xp(800) = 5, '800 XP should be level 5';
  assert public.level_for_xp(4050) = 10, '4050 XP should be level 10';
  assert public.level_for_xp(9800) = 15, '9800 XP should be level 15';

  -- Seed auth.users + profiles + settings + streaks (as postgres)
  insert into auth.users (id, email) values
    (v_mentor1, 'mentor1@test.local'),
    (v_mentor2, 'mentor2@test.local'),
    (v_stu_a, 'student_a@test.local'),
    (v_stu_b, 'student_b@test.local');

  insert into public.profiles (id, role, display_name, nickname, mentor_id) values
    (v_mentor1, 'mentor', 'Kal', 'CoachKal', null),
    (v_mentor2, 'mentor', 'Other Mentor', 'CoachTwo', null),
    (v_stu_a, 'student', 'Abebe Real', 'FlashAbebe', v_mentor1),
    (v_stu_b, 'student', 'Sara Real', 'AceSara', v_mentor1);

  insert into public.student_settings (student_id, grade) values
    (v_stu_a, 11),
    (v_stu_b, 11);

  insert into public.streaks (student_id, current_streak, longest_streak, last_active_date, freezes) values
    (v_stu_a, 5, 5, (now() at time zone 'Africa/Addis_Ababa')::date - 2, 1),
    (v_stu_b, 12, 12, (now() at time zone 'Africa/Addis_Ababa')::date - 2, 0);

  v_today := (now() at time zone 'Africa/Addis_Ababa')::date;

  -- 2. XP dedupe + daily auto-XP cap + double XP exemption for conversion
  v_xp := public.award_xp(v_stu_a, 60, 'checkin', 'dedupe-test-1', 'study_block', v_block_today);
  assert v_xp = 60, 'First award_xp should award 60';
  v_xp := public.award_xp(v_stu_a, 60, 'checkin', 'dedupe-test-1', 'study_block', v_block_today);
  assert v_xp = 0, 'Duplicate dedupe_key must award 0';
  v_xp := public.award_xp(v_stu_a, 60, 'checkin', 'dedupe-test-2', 'study_block', v_block_today);
  assert v_xp = 40, 'Auto XP daily cap (100) must clamp second auto award to 40';

  -- Clean up test ledger entries for stu_a before streak tests
  delete from public.xp_ledger where student_id = v_stu_a;

  -- 3. Streak freeze usage (stu_a missed 1 day with 1 freeze -> keeps streak 5, 0 freezes left)
  perform set_config('request.jwt.claim.sub', v_stu_a::text, true);
  perform set_config('request.jwt.claim.role', 'authenticated', true);
  set local role authenticated;

  v_sync := public.sync_streak(null);
  assert (v_sync->>'current_streak')::int = 5, 'Freeze should keep streak at 5';
  assert (v_sync->>'freezes')::int = 0, 'Freeze should be consumed';
  assert (v_sync->>'freezes_used')::int = 1, 'freezes_used should be 1';
  assert (v_sync->>'streak_lost')::boolean = false, 'streak_lost should be false';

  -- 4. Streak break conversion XP (stu_b missed 1 day with 0 freezes on 12-day streak -> 24 XP, even with double XP)
  reset role;
  update public.student_settings
  set double_xp_until = now() + interval '1 day'
  where student_id = v_stu_b;

  perform set_config('request.jwt.claim.sub', v_stu_b::text, true);
  set local role authenticated;

  v_sync := public.sync_streak(null);
  assert (v_sync->>'streak_lost')::boolean = true, 'stu_b streak should be lost';
  assert (v_sync->>'current_streak')::int = 0, 'stu_b current_streak should reset to 0';
  assert (v_sync->>'conversion_xp')::int = 24, '12-day streak converts to 24 XP (not doubled)';

  -- 5. RLS isolation: student A cannot read student B's rows or insert into xp_ledger
  perform set_config('request.jwt.claim.sub', v_stu_a::text, true);
  set local role authenticated;

  select count(*) into v_count from public.xp_ledger where student_id = v_stu_b;
  assert v_count = 0, 'Student A must not see Student B xp_ledger';

  select count(*) into v_count from public.profiles where id = v_stu_b;
  assert v_count = 0, 'Student A must not direct-select Student B profile';

  begin
    insert into public.xp_ledger (student_id, amount, reason, dedupe_key, local_day)
    values (v_stu_a, 999, 'bonus', 'cheat-1', v_today);
    raise exception 'FAIL: Student A was able to insert into xp_ledger';
  exception when insufficient_privilege then
    null; -- expected
  end;

  -- Student A cannot insert a past study block
  begin
    insert into public.study_blocks (student_id, title, planned_date, start_time, duration_min, created_by)
    values (v_stu_a, 'Backdated', v_today - 1, '10:00:00', 30, v_stu_a);
    raise exception 'FAIL: Student A inserted a past study block';
  exception when insufficient_privilege then
    null; -- expected
  end;

  -- 6. Check-in window and 80% rule
  reset role;
  insert into public.study_blocks (id, student_id, title, planned_date, start_time, duration_min, created_by)
  values (
    v_block_today,
    v_stu_a,
    'Active Window Block',
    v_today,
    ((now() at time zone 'Africa/Addis_Ababa')::time),
    25,
    v_stu_a
  );
  insert into public.study_blocks (id, student_id, title, planned_date, start_time, duration_min, created_by)
  values (
    v_block_early,
    v_stu_a,
    'Future Window Block',
    v_today,
    (((now() at time zone 'Africa/Addis_Ababa') + interval '3 hours')::time),
    25,
    v_stu_a
  );

  perform set_config('request.jwt.claim.sub', v_stu_a::text, true);
  set local role authenticated;

  begin
    perform public.start_check_in(v_block_early);
    raise exception 'FAIL: start_check_in allowed outside window';
  exception when others then
    null; -- expected window error
  end;

  v_res := public.start_check_in(v_block_today);
  assert (v_res->>'status') = 'started', 'Check-in should start';

  -- Completing immediately (< 80%) must fail
  begin
    perform public.complete_check_in(v_block_today);
    raise exception 'FAIL: complete_check_in allowed before 80%% elapsed';
  exception when others then
    null; -- expected 80% error
  end;

  -- Backdate started_at by 21 min (> 80% of 25 min) as postgres, then complete as student A
  reset role;
  update public.check_ins
  set started_at = now() - interval '21 minutes'
  where block_id = v_block_today;

  perform set_config('request.jwt.claim.sub', v_stu_a::text, true);
  set local role authenticated;

  v_res := public.complete_check_in(v_block_today);
  assert (v_res->>'xp_gained')::int > 0, 'Completed check-in should award XP';

  -- 7. Duplicate image_hash rejected & student cannot self-approve
  v_res := public.submit_work(
    v_stu_a::text || '/sheet1.jpg',
    repeat('a', 64),
    null,
    null,
    'Done'
  );
  v_sub_a := (v_res->>'id')::uuid;

  begin
    perform public.submit_work(
      v_stu_a::text || '/sheet2.jpg',
      repeat('a', 64),
      null,
      null,
      'Duplicate'
    );
    raise exception 'FAIL: Duplicate image_hash was allowed';
  exception when others then
    null; -- expected duplicate hash rejection
  end;

  begin
    perform public.review_submission(v_sub_a, true, 30, 'Self approve');
    raise exception 'FAIL: Student approved own submission';
  exception when others then
    null; -- expected authorization failure
  end;

  -- 8. Other mentor (mentor2) isolation
  reset role;
  perform set_config('request.jwt.claim.sub', v_mentor2::text, true);
  set local role authenticated;

  assert public.is_mentor_of(v_stu_a) = false, 'Mentor 2 must not be mentor of stu_a';
  assert jsonb_array_length(public.get_mentor_overview()) = 0, 'Mentor 2 overview must be empty';

  begin
    perform public.review_submission(v_sub_a, true, 10, 'Cross mentor');
    raise exception 'FAIL: Mentor 2 reviewed Mentor 1 student submission';
  exception when others then
    null; -- expected authorization failure
  end;

  -- 9. Mentor 1 approves stu_a submission cleanly
  reset role;
  perform set_config('request.jwt.claim.sub', v_mentor1::text, true);
  set local role authenticated;

  v_res := public.review_submission(v_sub_a, true, 10, 'Great work');
  assert (v_res->>'status') = 'approved', 'Mentor 1 should approve';
  assert (v_res->>'xp_awarded')::int = 30, 'Base 20 + bonus 10 should award 30 XP';

  reset role;
end $$;

rollback;
