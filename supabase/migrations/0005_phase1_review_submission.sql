-- Final Boss — Phase 1 Mentor Submission Review RPC
-- Derived from DATABASE.md, GAMIFICATION.md, and SECURITY.md.
-- Code-only migration; apply after 0004_phase1_submit_work.sql.

create or replace function public.review_submission(
  p_id uuid,
  p_approve boolean,
  p_bonus_xp int default 0,
  p_feedback text default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_sub public.submissions%rowtype;
  v_max_bonus int;
  v_base_xp int;
  v_bonus int := 0;
  v_awarded int := 0;
  v_status text;
begin
  if v_uid is null then
    raise exception 'Authentication required.';
  end if;
  if p_id is null or p_approve is null then
    raise exception 'Submission id and decision are required.';
  end if;

  select *
  into v_sub
  from public.submissions s
  where s.id = p_id
  for update;

  if not found then
    raise exception 'Submission not found.';
  end if;

  if not public.is_mentor_of(v_sub.student_id) then
    raise exception 'Not authorized to review this submission.';
  end if;

  if v_sub.status <> 'pending' then
    raise exception 'This submission was already reviewed.';
  end if;

  v_max_bonus := public.cfg_num('submission_max_bonus_xp', 30)::int;
  v_base_xp := public.cfg_num('submission_base_xp', 20)::int;

  if p_approve then
    v_bonus := greatest(0, least(coalesce(p_bonus_xp, 0), v_max_bonus));
    v_status := 'approved';
  else
    v_bonus := 0;
    v_status := 'rejected';
  end if;

  update public.submissions
  set status = v_status,
      reviewer_id = v_uid,
      feedback = nullif(trim(coalesce(p_feedback, '')), ''),
      bonus_xp = v_bonus,
      reviewed_at = now()
  where id = p_id;

  if p_approve then
    v_awarded := public.award_xp(
      v_sub.student_id,
      v_base_xp + v_bonus,
      'submission',
      'submission:' || p_id::text,
      'submission',
      p_id
    );
  end if;

  return jsonb_build_object(
    'id', p_id,
    'status', v_status,
    'bonus_xp', v_bonus,
    'xp_awarded', v_awarded
  );
end;
$$;

revoke all on function public.review_submission(uuid, boolean, int, text) from public;
grant execute on function public.review_submission(uuid, boolean, int, text) to authenticated;
