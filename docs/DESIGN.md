# DESIGN.md — UI/UX guide

Audience: two 11th graders (about 16-17) and their mentor. The app must feel like a **game HUD**, not a school portal. Fun and energetic, but not childish.

## 1. Design principles
1. **Game feel first.** Every action gives instant feedback: animation, haptic, sound (optional), number count-up.
2. **One clear next action** on every screen. A big button, not a menu maze.
3. **Show progress everywhere.** Bars, flames, levels, countdowns.
4. **Rivalry is visible.** The other student's position is always one tap away.
5. **Fast.** Home loads from cache first, then refreshes. No blocking spinners on the whole screen.
6. **Readable.** Large touch targets (min 48dp), strong contrast, simple English.

## 2. Design tokens (use these, no raw hex in widgets)
**Dark theme is default.**
| Token | Value | Use |
|---|---|---|
| `bg` | `#0F1220` | app background |
| `surface` | `#1A1F36` | cards |
| `surfaceHigh` | `#242A47` | raised cards, inputs |
| `primary` | `#7C5CFF` | main buttons, selected |
| `xpGold` | `#FFC845` | XP, level, rewards |
| `flame` | `#FF8A3D` | streak |
| `success` | `#2ED573` | done, approved |
| `danger` | `#FF5C7A` | rejected, lost streak |
| `info` | `#38BDF8` | hints, links |
| `textHigh` | `#F4F5FB` | main text |
| `textMid` | `#A9AFCB` | secondary text |
Subject colors come from `subjects.color` (use a bright palette).

**Typography:** headings `Baloo 2` (bold, rounded, playful), body `Nunito`. Bundle font files in `assets/fonts/` (do not rely on internet).
Scale: display 32, title 22, subtitle 18, body 16, caption 13. Numbers (XP, streak) use heavy weight and tabular figures.

**Spacing:** 4 / 8 / 12 / 16 / 24 / 32. **Radius:** cards 20, buttons 16, chips 999. **Elevation:** use soft glow (colored shadow) instead of gray shadows for key elements.

## 3. Reusable widgets (build these early in `shared/widgets/`)
- `XpBar` — animated fill, level badge at left, "340 / 450 XP" label.
- `StreakFlame` — flame icon with number; animated when active; gray ember when streak is 0; small snowflake chips for freezes.
- `GameCard` — rounded surface with optional colored top accent.
- `BigButton` — full-width, primary, with press-down animation and haptic.
- `QuestTile` — icon, title, progress, XP reward, checkmark animation.
- `RivalryCard` — avatars, XP difference, "how to catch up" line.
- `RewardPopup` — confetti + XP count-up + level-up banner + chest opening.
- `CountdownPill` — "Exam in 41 days".
- `EmptyState`, `ErrorState`, `OfflineBanner`.

## 4. Student screens (bottom navigation: Home, Plan, Arena, Me)
**Home (HUD)**
- Top: avatar, nickname, level badge, `XpBar`, `StreakFlame` + freezes.
- `CountdownPill` for the exam.
- "Today" list: study blocks as cards with Start button (primary) or Done check.
- Daily quests (3 `QuestTile`s) and the chest.
- Floating **Upload work** camera button.

**Plan**
- Week strip (Mon-Sun) + list of blocks per day. Tap + to add a block: subject, title, time, duration, repeat weekly toggle (creates 4 weeks of blocks).
- Colored by subject. Past days are read-only.

**Study session (full screen, opens from Start)**
- Big timer ring, subject name, motivational line.
- "Done" button is disabled (with a gentle hint) until 80% of time has passed.
- On finish: `RewardPopup`.

**Upload work**
- Camera / gallery → preview → pick subject (+ optional note) → upload with progress.
- Status chips afterwards: Pending, Approved (+XP), Rejected (with mentor feedback and "Try again").

**Arena**
- Segmented control: This week | All time.
- `RivalryCard` at top, then ranked list.
- Weekly prize banner ("Winner gets: ...") and countdown to week end.

**Me (profile)**
- Quest Score ring with two segments (Effort / Readiness) and a "how to raise it" tip.
- Stats: longest streak, total XP, approved uploads, mock history chart.
- Badges grid (locked badges shown as silhouettes).

## 5. Mentor screens (bottom navigation: Dashboard, Review, Students, Settings)
**Dashboard:** one card per student: Quest Score, streak, XP this week, last active, red dot for pending reviews. Tap → student detail.
**Review queue:** big image viewer with pinch zoom; buttons Approve / Reject; slider for bonus XP (0-30); quick feedback chips ("Great work", "Unclear photo", "Redo question 3") + free text. Next item loads automatically.
**Student detail:** 14-day adherence heatmap, XP history, upcoming schedule, mock tests list + add form, exam date and target settings.
**Settings:** subjects, weekly prize, double-XP toggle, create student account, baseline readiness.
Mentor UI is calmer and denser than the student UI, but uses the same tokens.

## 6. Motion and feedback
- XP numbers count up (600 ms). Level-up: confetti + banner + haptic heavy.
- Streak extends: flame pulse. Streak lost: flame fades to an ember with a kind message and the conversion XP shown.
- Chest: shake → open → reward flies to XP bar.
- Respect system "reduce motion" setting.
- Sounds: optional, off by default, toggle in Me.

## 7. Copy tone
Short, playful, encouraging. Examples: "Day 6. Don't break the chain!", "35 XP to catch Sara", "Nice. That worksheet earned +30 XP". Never shame ("You failed"). Rejection copy: "Almost there. Check the mentor's note and try again."

## 8. Accessibility and quality
- Contrast ratio at least 4.5:1 for text. Don't rely on color alone (add icons/labels).
- Support font scaling up to 1.3x without breaking layout.
- Test on small screens (360×640) and a low-end Android device.
- Every screen has loading (skeleton), empty, error, and offline states.

## 9. Localization
English first. All strings in `lib/core/strings.dart`. Leave room to add Amharic and Afaan Oromo later (text must be able to grow 30% in length).
