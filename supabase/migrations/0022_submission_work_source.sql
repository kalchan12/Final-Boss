-- Final Boss — Submission Work Source (School Worksheet, Mentor Worksheet, Student Question)
-- Syncs student upload categorization directly with the mentor review queue.
-- Code-only migration; apply after 0021_weekly_prize_money.sql.

alter table public.submissions
  add column if not exists work_source text not null default 'school_worksheet'
  check (work_source in ('school_worksheet', 'mentor_worksheet', 'student_question'));

drop function if exists public.submit_work(text, text, uuid, uuid, text);

create or replace function public.submit_work(
  p_storage_path text,
  p_image_hash text,
  p_subject_id uuid default null,
  p_block_id uuid default null,
  p_note text default null,
  p_work_source text default 'school_worksheet'
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_today date;
  v_tz text;
  v_limit int;
  v_today_count int;
  v_source text;
  v_row public.submissions%rowtype;
begin
  if v_uid is null then
    raise exception 'Authentication required.';
  end if;

  if p_storage_path is null
     or p_storage_path like '%..%'
     or p_storage_path !~ ('^' || v_uid::text || '/[A-Za-z0-9_-]+\.(jpg|jpeg|png)$') then
    raise exception 'Invalid submission storage path.';
  end if;

  if p_image_hash is null or p_image_hash !~ '^[0-9a-fA-F]{64}$' then
    raise exception 'Invalid image hash.';
  end if;

  v_source := coalesce(nullif(trim(p_work_source), ''), 'school_worksheet');
  if v_source not in ('school_worksheet', 'mentor_worksheet', 'student_question') then
    raise exception 'Invalid work source.';
  end if;

  select coalesce(p.timezone, 'Africa/Addis_Ababa')
  into v_tz
  from public.profiles p
  where p.id = v_uid;

  v_today := (now() at time zone v_tz)::date;
  v_limit := public.cfg_num('submission_daily_limit', 20)::int;

  select count(*)::int
  into v_today_count
  from public.submissions s
  where s.student_id = v_uid
    and (s.created_at at time zone v_tz)::date = v_today;

  if v_today_count >= v_limit then
    raise exception 'Daily upload limit reached (% per day).', v_limit;
  end if;

  if exists (
    select 1
    from public.submissions s
    where s.student_id = v_uid
      and s.image_hash = lower(p_image_hash)
  ) then
    raise exception 'You already uploaded this photo.';
  end if;

  insert into public.submissions (
    student_id,
    subject_id,
    block_id,
    storage_path,
    image_hash,
    note,
    work_source,
    status,
    bonus_xp
  )
  values (
    v_uid,
    p_subject_id,
    p_block_id,
    p_storage_path,
    lower(p_image_hash),
    nullif(trim(coalesce(p_note, '')), ''),
    v_source,
    'pending',
    0
  )
  returning * into v_row;

  return jsonb_build_object(
    'id', v_row.id,
    'student_id', v_row.student_id,
    'subject_id', v_row.subject_id,
    'block_id', v_row.block_id,
    'storage_path', v_row.storage_path,
    'note', v_row.note,
    'work_source', v_row.work_source,
    'status', v_row.status,
    'bonus_xp', v_row.bonus_xp,
    'created_at', v_row.created_at
  );
end;
$$;

revoke all on function public.submit_work(text, text, uuid, uuid, text, text) from public;
grant execute on function public.submit_work(text, text, uuid, uuid, text, text) to authenticated;
