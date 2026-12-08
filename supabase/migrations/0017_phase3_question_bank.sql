-- Final Boss — Phase 3 Task 4: Mentor Question Bank (MCQ) + Practice Mode
-- Derived from DATABASE.md section 3 and SECURITY.md.
-- Code-only migration; apply after 0016_phase2_student_detail.sql.

insert into public.game_config (key, value, description) values
  ('practice_correct_xp', 5, 'XP awarded the first time a student answers a mentor question correctly')
on conflict (key) do nothing;

create table if not exists public.questions (
  id uuid primary key default gen_random_uuid(),
  mentor_id uuid not null references public.profiles(id) on delete cascade,
  subject_id uuid references public.subjects(id) on delete set null,
  text text not null check (char_length(trim(text)) between 4 and 600),
  options jsonb not null check (
    jsonb_typeof(options) = 'array'
    and jsonb_array_length(options) between 2 and 6
  ),
  correct_index int not null check (correct_index >= 0 and correct_index < 6),
  explanation text,
  created_at timestamptz not null default now(),
  constraint questions_correct_in_bounds check (correct_index < jsonb_array_length(options))
);

create index if not exists questions_mentor_subject_idx
  on public.questions (mentor_id, subject_id, created_at desc);

create table if not exists public.question_attempts (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  question_id uuid not null references public.questions(id) on delete cascade,
  chosen_index int not null check (chosen_index >= 0 and chosen_index < 6),
  correct boolean not null,
  created_at timestamptz not null default now()
);

create index if not exists question_attempts_student_question_idx
  on public.question_attempts (student_id, question_id, created_at desc);

alter table public.questions enable row level security;
alter table public.question_attempts enable row level security;

-- Mentors manage their own question bank; students access questions only via
-- get_practice_questions() so correct_index is never exposed before submission.
drop policy if exists "questions_mentor_all" on public.questions;
create policy "questions_mentor_all"
  on public.questions
  for all
  to authenticated
  using (
    mentor_id = auth.uid()
    and exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.role = 'mentor'
    )
  )
  with check (
    mentor_id = auth.uid()
    and exists (
      select 1 from public.profiles p
      where p.id = auth.uid() and p.role = 'mentor'
    )
  );

drop policy if exists "question_attempts_select_own_or_mentor" on public.question_attempts;
create policy "question_attempts_select_own_or_mentor"
  on public.question_attempts
  for select
  to authenticated
  using (
    student_id = auth.uid()
    or public.is_mentor_of(student_id)
  );

create or replace function public.get_practice_questions(
  p_subject_id uuid default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_mentor_id uuid;
  v_items jsonb := '[]'::jsonb;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  select p.mentor_id
  into v_mentor_id
  from public.profiles p
  where p.id = v_uid
    and p.role = 'student';

  if v_mentor_id is null then
    raise exception 'Student profile not found';
  end if;

  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'id', q.id,
        'subject_id', q.subject_id,
        'subject_name', s.name,
        'subject_color', s.color,
        'text', q.text,
        'options', q.options,
        'attempted', exists (
          select 1 from public.question_attempts qa
          where qa.student_id = v_uid and qa.question_id = q.id
        ),
        'already_correct', exists (
          select 1 from public.question_attempts qa
          where qa.student_id = v_uid
            and qa.question_id = q.id
            and qa.correct = true
        )
      )
      order by (
        exists (
          select 1 from public.question_attempts qa
          where qa.student_id = v_uid
            and qa.question_id = q.id
            and qa.correct = true
        )
      ) asc, q.created_at desc
    ),
    '[]'::jsonb
  )
  into v_items
  from public.questions q
  left join public.subjects s on s.id = q.subject_id
  where q.mentor_id = v_mentor_id
    and (p_subject_id is null or q.subject_id = p_subject_id);

  return v_items;
end;
$$;

revoke all on function public.get_practice_questions(uuid) from public;
grant execute on function public.get_practice_questions(uuid) to authenticated;

create or replace function public.submit_question_attempt(
  p_question_id uuid,
  p_chosen_index int
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_mentor_id uuid;
  v_q public.questions%rowtype;
  v_option_count int;
  v_correct boolean;
  v_xp_per_q int;
  v_xp_gained int := 0;
  v_total_xp bigint := 0;
  v_level int := 1;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  select p.mentor_id
  into v_mentor_id
  from public.profiles p
  where p.id = v_uid
    and p.role = 'student';

  if v_mentor_id is null then
    raise exception 'Only students can submit practice attempts';
  end if;

  select *
  into v_q
  from public.questions q
  where q.id = p_question_id;

  if not found or v_q.mentor_id <> v_mentor_id then
    raise exception 'Question not found';
  end if;

  v_option_count := jsonb_array_length(v_q.options);
  if p_chosen_index is null or p_chosen_index < 0 or p_chosen_index >= v_option_count then
    raise exception 'Invalid answer choice';
  end if;

  v_correct := (p_chosen_index = v_q.correct_index);

  insert into public.question_attempts (student_id, question_id, chosen_index, correct)
  values (v_uid, p_question_id, p_chosen_index, v_correct);

  if v_correct then
    v_xp_per_q := public.cfg_num('practice_correct_xp', 5)::int;
    v_xp_gained := public.award_xp(
      p_student => v_uid,
      p_amount => v_xp_per_q,
      p_reason => 'quest',
      p_dedupe_key => 'practice:' || p_question_id::text,
      p_ref_type => 'question',
      p_ref_id => p_question_id
    );
  end if;

  select coalesce(sum(xl.amount), 0)
  into v_total_xp
  from public.xp_ledger xl
  where xl.student_id = v_uid;

  v_level := public.level_for_xp(v_total_xp);

  return jsonb_build_object(
    'correct', v_correct,
    'correct_index', v_q.correct_index,
    'explanation', coalesce(v_q.explanation, ''),
    'xp_gained', v_xp_gained,
    'total_xp', v_total_xp,
    'level', v_level
  );
end;
$$;

revoke all on function public.submit_question_attempt(uuid, int) from public;
grant execute on function public.submit_question_attempt(uuid, int) to authenticated;
