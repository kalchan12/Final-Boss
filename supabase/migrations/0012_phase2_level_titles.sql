-- Final Boss — Phase 2 Task 5: Level Titles Helper
-- Derived from GAMIFICATION.md section 4.
-- Code-only migration; apply after 0011_phase2_daily_quests.sql.

create or replace function public.level_title(p_level int)
returns text
language sql
immutable
as $$
  select case
    when coalesce(p_level, 1) <= 1 then 'Rookie'
    when p_level <= 3 then 'Apprentice'
    when p_level <= 5 then 'Scholar'
    when p_level <= 8 then 'Strategist'
    when p_level <= 11 then 'Master'
    else 'Legend'
  end;
$$;

revoke all on function public.level_title(int) from public;
grant execute on function public.level_title(int) to authenticated;
