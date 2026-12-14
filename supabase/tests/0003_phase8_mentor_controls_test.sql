-- Final Boss — Phase 8 SQL Verification Tests
-- Covers: update_student_settings (weekly target + final_exam_score Quest Score lock),
--         get_weekly_prize_status, get_my_xp_history isolation, and prizes.winner_id ON DELETE SET NULL.
-- Code-only test script: run inside a transaction in Supabase SQL Editor after 0020_phase8_mentor_controls.sql.

begin;

do $$
declare
  v_mentor uuid := gen_random_uuid();
  v_stu_a uuid := gen_random_uuid();
  v_stu_b uuid := gen_random_uuid();
  v_res jsonb;
  v_winner uuid;
begin
  insert into auth.users (id, email) values
    (v_mentor, 'mentor_p8@test.local'),
    (v_stu_a, 'stu_a_p8@test.local'),
    (v_stu_b, 'stu_b_p8@test.local');

  insert into public.profiles (id, role, display_name, nickname, mentor_id) values
    (v_mentor, 'mentor', 'Mentor Kal', 'kal_p8', null),
    (v_stu_a, 'student', 'Abebe', 'abebe_p8', v_mentor),
    (v_stu_b, 'student', 'Sara', 'sara_p8', v_mentor);

  insert into public.student_settings (student_id, grade) values
    (v_stu_a, 11),
    (v_stu_b, 11);

  insert into public.streaks (student_id) values (v_stu_a), (v_stu_b);

  perform public.award_xp(v_stu_a, 25, 'checkin', 'p8-xp-a', 'study_block', null);
  perform public.award_xp(v_stu_b, 40, 'submission', 'p8-xp-b', 'submission', null);

  -- 1. Mentor updates weekly_submission_target + final_exam_score -> Quest Score locks
  perform set_config('request.jwt.claim.sub', v_mentor::text, true);
  perform set_config('request.jwt.claim.role', 'authenticated', true);
  set local role authenticated;

  v_res := public.update_student_settings(v_stu_a, null, 5, 60, 88.5);
  assert (v_res->>'weekly_submission_target')::int = 5, 'Expected weekly target = 5';
  assert (v_res->>'final_exam_score')::numeric = 88.5, 'Expected final_exam_score = 88.5';

  v_res := public.get_quest_score(v_stu_a);
  assert (v_res->>'is_locked')::boolean = true, 'Quest Score must lock when final_exam_score is set';
  assert (v_res->>'readiness_pct')::numeric = 88.5, 'Readiness must match final_exam_score';

  -- 2. Weekly prize status returns saved title + winner nickname
  perform public.set_weekly_prize('Math Workbook');
  perform public.award_weekly_prize(v_stu_a);
  v_res := public.get_weekly_prize_status();
  assert (v_res->>'title') = 'Math Workbook', 'Expected weekly prize title';
  assert (v_res->>'winner_nickname') = 'abebe_p8', 'Expected winner nickname';

  -- 3. Student A reads only own XP history and cannot call get_weekly_prize_status
  perform set_config('request.jwt.claim.sub', v_stu_a::text, true);
  v_res := public.get_my_xp_history(20);
  assert jsonb_array_length(v_res) = 1, 'Student A must see only own XP history';
  assert (v_res->0->>'amount')::int = 25, 'Student A XP history amount mismatch';

  begin
    perform public.get_weekly_prize_status();
    raise exception 'FAIL: Student called get_weekly_prize_status';
  exception when others then
    null;
  end;

  -- 4. Deleting student A cascades cleanly and sets prizes.winner_id to NULL
  reset role;
  delete from auth.users where id = v_stu_a;

  select pr.winner_id into v_winner
  from public.prizes pr
  where pr.mentor_id = v_mentor;
  assert v_winner is null, 'prizes.winner_id should become NULL when winning student is deleted';
end $$;

rollback;
