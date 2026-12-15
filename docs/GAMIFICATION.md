# GAMIFICATION.md

All numbers below are **defaults stored in the `game_config` table**. Never hardcode them in Flutter or in function bodies; read them from config so the mentor can tune the game without a new app version.

Goal: make students *want* to open the app every day, while rewarding **real, verified work**.

## 1. Two separate numbers
- **XP** = game currency. Drives levels, streak rewards, and the leaderboard.
- **Quest Score (0-100)** = the mentor's health metric. 50 points effort + 50 points exam readiness. It is not a game currency and is not used for ranking.

## 2. XP sources
| Source | XP | Rules |
|---|---|---|
| Study check-in (a finished block) | 10 | Needs ≥ 80% of planned time (server measured). Max 3 XP-bearing blocks per day |
| First check-in of the day | +5 | |
| Daily streak bonus | `min(streak_day, 10) × 2` (max 20) | Given once per day when the streak extends |
| Submission approved | 20 + mentor bonus (0-30) | Mentor can reward quality |
| Mock test entered by mentor | `score_pct` XP (80% → 80 XP) | +25 "boss bonus" if better than the previous mock |
| Daily quests | 10 / 10 / 15 | See section 5 |
| Mystery chest | 5-25 random | Opens when all daily quests are done (variable reward) |
| Practice MCQ (`practice_correct_xp`) | 5 | Awarded once per question on first correct answer (`0017`) |
| Streak conversion (when a streak breaks) | `streak_days × 2`, max 150 | Only if streak ≥ 3. See section 3 |

**Daily cap for automatic XP** (check-ins, streak bonus, quests, chest): 100 XP per day. Verified work (approved submissions, mock tests) is not capped.
**Double XP window:** mentor can set `double_xp_until` (e.g. weekend). Multiplies automatic and verified XP by 2 except streak conversion.

## 3. Streaks
- A **day counts** if the student has at least one completed check-in on that local day.
- Streak = consecutive counted days.
- **Freeze:** earned at every 5-day milestone (day 5, 10, 15 ...). Hold max 2. A freeze is used **automatically** when a day is missed: the streak stays alive and no day is added.
- **Missed day without a freeze:** streak resets to 0. If the streak was ≥ 3, the student gets **conversion XP** = `streak_days × 2` (max 150) so a loss still pays something. The UI shows "Streak lost, but your 12 days became 24 XP".
- `longest_streak` is kept forever and shown on the profile and leaderboard.
- Safety rule: conversion value must stay **lower** than the XP earned while building the streak, so breaking a streak on purpose is never a good strategy. Do not raise the multiplier above 2 without asking the owner.
- Processing is **lazy**: `sync_streak(student)` runs on app open and after every check-in. No cron needed in MVP.

## 4. Levels
`level = floor(sqrt(total_xp / 50)) + 1`
Level 2 at 50 XP, 3 at 200, 4 at 450, 5 at 800, 10 at 4050, 15 at 9800.
Level titles (shown on profile): 1 Rookie, 2-3 Apprentice, 4-5 Scholar, 6-8 Strategist, 9-11 Master, 12+ Legend.

## 5. Daily quests (Phase 2)
Created lazily on first app open each day (3 per student):
1. **Warm-up:** complete your first block today (+10 XP)
2. **Proof of work:** upload 1 worksheet photo (+10 XP, counts when submitted, XP when approved)
3. **Full house:** finish all blocks planned for today (+15 XP). If nothing is planned, this quest becomes "plan tomorrow" (+15 XP).
All three done → **mystery chest** with a short opening animation.

## 6. Leaderboard (Arena)
- **Weekly XP**: week runs Monday 00:00 to Sunday 23:59 in `Africa/Addis_Ababa`. Resets every week. The weekly winner gets the mentor's prize (stored in `prizes`, with optional `reward_amount_etb` cash pot shown on Home and Arena).
- **All-time XP**: lifetime ranking, never resets.
- With two students it is a **head-to-head rivalry card**: "You are 35 XP behind Sara. 2 blocks would take the lead." Always show a concrete way to close the gap.
- Show nicknames only (no real names).
- Tie-break: most verified submissions this week, then longest current streak.

## 7. Quest Score (0-100)
**Effort (0-50)**
- Consistency (0-20): `done_blocks / planned_blocks` over the last 14 days × 20 (cap at 20; no planned blocks → 0)
- Streak (0-10): `min(current_streak, 14) / 14 × 10`
- Work (0-20): `approved_submissions in last 14 days / (2 × weekly_submission_target)`, capped at 1, × 20

**Exam readiness (0-50)**
- Weighted average of the last 3 mock test scores, newest first, weights 0.5 / 0.3 / 0.2 (if fewer tests, renormalize weights) → `readiness_pct`
- Before any mock test: use `baseline_readiness` set by the mentor
- Readiness points = `readiness_pct × 0.5`
- When `final_exam_score` is set, readiness uses that value and the Quest Score is locked as the final record.

Show Quest Score with its two parts and a one-line "how to raise it" tip ("Finish 2 more planned blocks this week to gain about 3 points").

## 7b. Exam countdown
Home shows days left until `exam_date`. In the last 14 days, the Home HUD switches to "Final Sprint" styling and shows a daily target.

## 8. Badges (Phase 2, start small)
- First Blood (first check-in), Streak 7 / 14 / 30, Photo Pro (10 approved submissions), Comeback (return after a lost streak and reach 3 days), Early Bird (check-in before 07:00 five times), Night Owl is **not** offered (we do not reward late-night study), Boss Slayer (beat previous mock score 3 times).
- Badge rules run inside the same server functions that award XP.

## 9. Healthy engagement rules (important)
We want strong motivation, not a sleep-deprived kid.
- **Quiet hours:** no notifications between 21:30 and 06:30 local time.
- **No XP for late-night marathons:** the daily cap of 100 auto-XP prevents grinding.
- Streak pressure is softened by freezes and conversion XP, never by shame messages.
- Reward effort and improvement ("+12 points vs last week"), not only rank.
- Notification copy is friendly and short. Max 2 per day.

## 10. Mentor levers
Prizes per week, double-XP windows, bonus XP on submissions, baseline readiness, weekly submission target, exam date, adding subjects. Keep all of them in a simple mentor settings screen.
