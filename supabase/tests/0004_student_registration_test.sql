-- Final Boss — Student Self-Registration SQL Verification Script
-- Run inside Supabase SQL Editor (rolls back automatically at the end).

begin;

do $$
declare
  v_mentor_id uuid := gen_random_uuid();
  v_student_id uuid := gen_random_uuid();
  v_mentors jsonb;
  v_available boolean;
  v_profile jsonb;
begin
  -- Seed auth users + mentor profile.
  insert into auth.users (id, email)
  values
    (v_mentor_id, 'mentor-reg-test@example.com'),
    (v_student_id, 'student-reg-test@example.com');

  insert into public.profiles (id, role, display_name, nickname, mentor_id)
  values (v_mentor_id, 'mentor', 'Coach Reg', 'CoachRegTest', null);

  -- 1. list_available_mentors exposes mentor id/display_name/nickname.
  v_mentors := public.list_available_mentors();
  assert jsonb_array_length(v_mentors) >= 1, 'Expected at least 1 mentor';

  -- 2. is_nickname_available detects taken vs free nicknames (case-insensitive).
  v_available := public.is_nickname_available('coachregtest');
  assert v_available = false, 'Expected existing mentor nickname to be unavailable';

  v_available := public.is_nickname_available('FreshScholar99');
  assert v_available = true, 'Expected fresh nickname to be available';

  -- 3. Authenticated new student completes registration linked to default mentor.
  perform set_config('request.jwt.claim.sub', v_student_id::text, true);
  perform set_config('request.jwt.claim.role', 'authenticated', true);

  v_profile := public.complete_student_registration(
    p_display_name => 'Hana Bekele',
    p_nickname => 'FreshScholar99',
    p_mentor_id => null
  );

  assert v_profile->>'role' = 'student', 'Role must be forced to student';
  assert (v_profile->>'mentor_id')::uuid = v_mentor_id, 'Student should link to default mentor';

  assert exists (
    select 1 from public.student_settings ss
    where ss.student_id = v_student_id and ss.grade = 11
  ), 'student_settings row must be initialized';

  assert exists (
    select 1 from public.streaks st
    where st.student_id = v_student_id and st.current_streak = 0
  ), 'streaks row must be initialized';

  -- 4. Duplicate call is idempotent and never changes role.
  v_profile := public.complete_student_registration(
    p_display_name => 'Tampered Name',
    p_nickname => 'OtherNick',
    p_mentor_id => null
  );
  assert v_profile->>'nickname' = 'FreshScholar99', 'Existing profile must remain unchanged';

  -- 5. Another user cannot claim the taken nickname.
  perform set_config('request.jwt.claim.sub', gen_random_uuid()::text, true);
  begin
    perform public.complete_student_registration('Test User', 'freshscholar99', v_mentor_id);
    assert false, 'Should reject duplicate case-insensitive nickname';
  exception when others then
    -- expected
  end;
end $$;

rollback;
