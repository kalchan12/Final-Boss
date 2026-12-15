-- Final Boss — Cross-Role Integration & Avatar Verification Script
-- Run inside Supabase SQL Editor (rolls back automatically at the end).

begin;

do $$
declare
  v_mentor_id uuid := gen_random_uuid();
  v_student_id uuid := gen_random_uuid();
  v_parent_id uuid := gen_random_uuid();
  v_home jsonb;
  v_board jsonb;
  v_mentor_ov jsonb;
  v_parent_ov jsonb;
  v_relinked jsonb;
begin
  insert into public.mentor_invite_codes (code_hash, label, max_uses)
  values (encode(digest('CROSS-ROLE-2026', 'sha256'), 'hex'), 'Cross Role Test', 1);

  insert into auth.users (id, email)
  values
    (v_mentor_id, 'mentor-cross@example.com'),
    (v_student_id, 'student-cross@example.com'),
    (v_parent_id, 'parent-cross@example.com');

  -- Mentor registers with avatar_path.
  perform set_config('request.jwt.claim.sub', v_mentor_id::text, true);
  perform set_config('request.jwt.claim.role', 'authenticated', true);
  perform public.complete_user_registration(
    p_role => 'mentor',
    p_display_name => 'Coach Cross',
    p_nickname => 'CoachCrossTest',
    p_mentor_code => 'CROSS-ROLE-2026',
    p_avatar_path => v_mentor_id::text || '/avatar.jpg'
  );

  -- Student registers with avatar_path.
  perform set_config('request.jwt.claim.sub', v_student_id::text, true);
  perform public.complete_user_registration(
    p_role => 'student',
    p_display_name => 'Abebe Cross',
    p_nickname => 'AbebeCrossTest',
    p_mentor_id => v_mentor_id,
    p_avatar_path => v_student_id::text || '/avatar.jpg'
  );

  v_home := public.get_home_summary();
  assert v_home->>'avatar_path' = v_student_id::text || '/avatar.jpg',
    'Home summary must include avatar_path';

  v_board := public.get_leaderboard('week');
  assert (v_board->'entries'->0->>'avatar_path') = v_student_id::text || '/avatar.jpg',
    'Leaderboard entry must include avatar_path';

  -- Non-parent cannot call link_parent_to_student.
  begin
    perform public.link_parent_to_student('AbebeCrossTest');
    assert false, 'Student must not call link_parent_to_student';
  exception when others then
    -- expected
  end;

  -- Mentor overview includes avatar_path.
  perform set_config('request.jwt.claim.sub', v_mentor_id::text, true);
  v_mentor_ov := public.get_mentor_overview();
  assert (v_mentor_ov->0->>'avatar_path') = v_student_id::text || '/avatar.jpg',
    'Mentor overview must include avatar_path';

  -- Parent registers, then simulates student unlink + recovery via link_parent_to_student.
  perform set_config('request.jwt.claim.sub', v_parent_id::text, true);
  perform public.complete_user_registration(
    p_role => 'parent',
    p_display_name => 'Mom Cross',
    p_nickname => 'MomCrossTest',
    p_student_nickname => 'AbebeCrossTest'
  );

  v_parent_ov := public.get_parent_overview();
  assert (v_parent_ov->>'linked')::boolean = true, 'Parent overview should be linked';
  assert v_parent_ov->>'mentor_nickname' = 'CoachCrossTest', 'Parent overview should include mentor nickname';
  assert v_parent_ov->>'avatar_path' = v_student_id::text || '/avatar.jpg', 'Parent overview should include student avatar_path';

  -- Clear linked_student_id (simulates student deletion ON DELETE SET NULL).
  update public.profiles set linked_student_id = null where id = v_parent_id;
  v_parent_ov := public.get_parent_overview();
  assert (v_parent_ov->>'linked')::boolean = false, 'Unlinked parent must get linked=false cleanly';

  v_relinked := public.link_parent_to_student('abebecrosstest');
  assert (v_relinked->>'linked_student_id')::uuid = v_student_id, 'Parent re-link must restore student link';
end $$;

rollback;
