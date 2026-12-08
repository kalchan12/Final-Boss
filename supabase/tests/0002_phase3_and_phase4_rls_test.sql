-- Final Boss — Phase 3 & Phase 4 SQL RLS & RPC Verification Tests
-- Code-only SQL verification script (wrapped in ROLLBACK). Apply after 0018_phase4_game_lock.sql.

begin;

do $$
declare
  v_mentor uuid := gen_random_uuid();
  v_student_a uuid := gen_random_uuid();
  v_student_b uuid := gen_random_uuid();
  v_sub_id uuid := gen_random_uuid();
  v_q_id uuid := gen_random_uuid();
  v_res jsonb;
  v_code text;
begin
  -- Seed minimal auth.users + profiles
  insert into auth.users (id, email) values
    (v_mentor, 'mentor_p4@test.local'),
    (v_student_a, 'student_a_p4@test.local'),
    (v_student_b, 'student_b_p4@test.local');

  insert into public.profiles (id, role, display_name, nickname, mentor_id) values
    (v_mentor, 'mentor', 'Mentor Kal', 'kal_p4', null),
    (v_student_a, 'student', 'Abebe', 'abebe_p4', v_mentor),
    (v_student_b, 'student', 'Sara', 'sara_p4', v_mentor);

  insert into public.student_settings (student_id, grade) values
    (v_student_a, 11),
    (v_student_b, 11);

  insert into public.streaks (student_id) values (v_student_a), (v_student_b);

  insert into public.subjects (id, mentor_id, name, color, icon)
  values (v_sub_id, v_mentor, 'Math', '#7C5CFF', 'calculate');

  insert into public.questions (id, mentor_id, subject_id, text, options, correct_index, explanation)
  values (
    v_q_id,
    v_mentor,
    v_sub_id,
    'What is 2 + 2?',
    '["3","4","5","6"]'::jsonb,
    1,
    'Basic addition.'
  );

  -- 1. Student cannot select questions directly (protects correct_index before answering)
  perform set_config('request.jwt.claim.sub', v_student_a::text, true);
  perform set_config('request.jwt.claim.role', 'authenticated', true);
  set local role authenticated;

  if exists (select 1 from public.questions where id = v_q_id) then
    raise exception 'RLS failure: student read questions table directly';
  end if;

  -- 2. Student reads practice questions via RPC without correct_index
  v_res := public.get_practice_questions(v_sub_id);
  if (v_res->0 ? 'correct_index') then
    raise exception 'Security failure: get_practice_questions exposed correct_index';
  end if;

  -- 3. Student submits right answer and earns 5 XP once (no repeat farm)
  v_res := public.submit_question_attempt(v_q_id, 1);
  if coalesce((v_res->>'correct')::boolean, false) is not true
     or coalesce((v_res->>'xp_gained')::int, 0) <= 0 then
    raise exception 'Expected XP on first right practice answer';
  end if;

  v_res := public.submit_question_attempt(v_q_id, 1);
  if coalesce((v_res->>'xp_gained')::int, -1) <> 0 then
    raise exception 'Repeat practice answer must award 0 XP';
  end if;

  -- 4. Student cannot insert directly into question_attempts or game_lock_settings
  begin
    insert into public.question_attempts (student_id, question_id, chosen_index, correct)
    values (v_student_a, v_q_id, 1, true);
    raise exception 'RLS failure: student inserted into question_attempts directly';
  exception when insufficient_privilege then
    null;
  end;

  -- 5. Student syncs own game-lock settings; Student B cannot read Student A's settings
  v_res := public.sync_game_lock_settings(true, array['com.example.game'], 2, now() + interval '30 days');
  if (v_res->>'blocked_event_count')::int <> 2 then
    raise exception 'Expected blocked_event_count = 2';
  end if;

  -- Unlock timestamp must be clamped to end of today (never 30 days ahead)
  if ((v_res->>'unlocked_until')::timestamptz > now() + interval '2 days') then
    raise exception 'Security failure: unlocked_until exceeded local day cap';
  end if;

  perform set_config('request.jwt.claim.sub', v_student_b::text, true);
  if exists (select 1 from public.game_lock_settings where student_id = v_student_a) then
    raise exception 'RLS failure: student B read student A game_lock_settings';
  end if;

  -- 6. Mentor issues fallback code and student A redeems it
  perform set_config('request.jwt.claim.sub', v_mentor::text, true);
  v_code := public.issue_game_lock_fallback_code(v_student_a);
  if char_length(v_code) <> 6 then
    raise exception 'Expected 6-char fallback code';
  end if;

  perform set_config('request.jwt.claim.sub', v_student_a::text, true);
  if public.verify_game_lock_fallback_code(v_code) is not true then
    raise exception 'Expected valid fallback code to unlock';
  end if;
  if public.verify_game_lock_fallback_code(v_code) is not false then
    raise exception 'Fallback code must be single-use';
  end if;

  reset role;
end $$;

rollback;
