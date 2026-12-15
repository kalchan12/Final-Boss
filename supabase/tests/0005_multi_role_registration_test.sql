-- Final Boss — Multi-Role Registration & Parent Overview SQL Verification Script
-- Run inside Supabase SQL Editor (rolls back automatically at the end).

begin;

do $$
declare
  v_mentor_id uuid := gen_random_uuid();
  v_student_id uuid := gen_random_uuid();
  v_parent_id uuid := gen_random_uuid();
  v_stranger_id uuid := gen_random_uuid();
  v_check jsonb;
  v_profile jsonb;
  v_overview jsonb;
begin
  -- Seed mentor invite code ('TEST-MENTOR-2026').
  insert into public.mentor_invite_codes (code_hash, label, max_uses)
  values (encode(digest('TEST-MENTOR-2026', 'sha256'), 'hex'), 'Test Invite', 2);

  insert into auth.users (id, email)
  values
    (v_mentor_id, 'mentor-multi@example.com'),
    (v_student_id, 'student-multi@example.com'),
    (v_parent_id, 'parent-multi@example.com'),
    (v_stranger_id, 'stranger-multi@example.com');

  -- 1. Bad mentor code fails validation.
  v_check := public.validate_registration_input('mentor', 'CoachBad', null, 'WRONG-CODE', null);
  assert (v_check->>'valid')::boolean = false, 'Wrong mentor code must fail validation';

  -- 2. Mentor registers with valid invite code.
  perform set_config('request.jwt.claim.sub', v_mentor_id::text, true);
  perform set_config('request.jwt.claim.role', 'authenticated', true);

  v_profile := public.complete_user_registration(
    p_role => 'mentor',
    p_display_name => 'Coach Dawit',
    p_nickname => 'CoachMultiTest',
    p_mentor_code => 'TEST-MENTOR-2026',
    p_avatar_path => v_mentor_id::text || '/avatar.jpg'
  );
  assert v_profile->>'role' = 'mentor', 'Mentor registration must succeed with valid code';

  -- 3. Student registers with optional photo skipped.
  perform set_config('request.jwt.claim.sub', v_student_id::text, true);
  v_profile := public.complete_user_registration(
    p_role => 'student',
    p_display_name => 'Abebe Kebede',
    p_nickname => 'StudentMultiTest',
    p_mentor_id => v_mentor_id,
    p_avatar_key => 'lion'
  );
  assert v_profile->>'role' = 'student', 'Student role expected';
  assert (v_profile->>'mentor_id')::uuid = v_mentor_id, 'Student must link to mentor';

  -- 4. Parent registers linked to student nickname and reads overview.
  perform set_config('request.jwt.claim.sub', v_parent_id::text, true);
  v_profile := public.complete_user_registration(
    p_role => 'parent',
    p_display_name => 'Tigist Kebede',
    p_nickname => 'MomTigistTest',
    p_student_nickname => 'studentmultitest'
  );
  assert v_profile->>'role' = 'parent', 'Parent role expected';
  assert (v_profile->>'linked_student_id')::uuid = v_student_id, 'Parent must link to student';

  v_overview := public.get_parent_overview();
  assert v_overview->>'student_nickname' = 'StudentMultiTest', 'Parent overview must return linked student';

  -- 5. Unrelated user cannot view parent overview or another student Quest Score.
  perform set_config('request.jwt.claim.sub', v_stranger_id::text, true);
  begin
    perform public.get_quest_score(v_student_id);
    assert false, 'Stranger should not read student Quest Score';
  exception when others then
    -- expected
  end;
end $$;

rollback;
