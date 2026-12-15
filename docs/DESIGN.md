# DESIGN.md: Final Boss Study Tracker (Flutter, Android only)

Read this before building or changing any screen. If a rule here conflicts with a quick shortcut, follow the rule.

## Product context
- Users: 11th-grade students on Android phones (main), and one mentor who monitors them.
- Feel: competitive and game-like (XP, streaks, leaderboard), but clear. Kids should know what to do in 2 seconds.
- The mentor view is a dashboard: who studied, what needs approval, who is falling behind.

## Principles
1. One primary action per screen. Everything else is secondary.
2. Show progress everywhere: XP, streak, score out of 100. Never hide the number the student cares about.
3. Reward quickly. Every completed action gives instant visual feedback (under 100 ms to start).
4. Calm base, loud moments. The UI is quiet by default; celebration is reserved for real wins (streak milestone, approval, rank change).
5. Fewer concepts per screen. If a screen needs a tutorial, simplify it.

## Anti-slop rules (do not do these)
- No purple-to-blue gradient backgrounds as the default look.
- No cards inside cards inside cards. One level of card, then plain layout.
- No emoji used as icons. Use one icon set (Material Symbols Rounded / Material Icons Rounded) consistently.
- No identical rows of icon + title + subtitle for every feature.
- No generic placeholder copy ("Welcome to your dashboard"). Write real, specific text.
- No different corner radius on every widget. Use the tokens below.
- No animation on everything. Animate state changes and rewards only.

## Design tokens (defaults; the owner may change these once, here, and nowhere else)
Build all of these in one `AppTheme` file (`ThemeData` with Material 3, `ColorScheme`, `TextTheme`, `ThemeExtension<AppPalette>` for custom tokens). Never hardcode colors, sizes or radii in widgets.

- **Themes (3 Gen-Z presets, selectable in Profile / Mentor Settings):**
  1. **Navy Dark (default):** Deep midnight navy background (`#070D1F`), navy surface (`#0F1A36`), cobalt-slate elevated field (`#182750`), hairline border (`#263B70`), electric blue accent (`#2E58FF`), crisp light text (`#F4F7FF`), muted slate text (`#A3B4DC`).
  2. **Clean Light:** Crisp daylight ice background (`#F4F7FC`), pure white surface (`#FFFFFF`), soft ice field (`#E9EFFA`), hairline border (`#D5DFEF`), electric cobalt accent (`#2455FF`), deep ink text (`#0F172A`), slate secondary (`#475569`).
  3. **Pinkish (for the ladies):** Warm blush background (`#FFF3F7`), crisp white surface (`#FFFFFF`), blush tint field (`#FCE4EE`), rose border (`#F5C7DA`), vivid berry-rose accent (`#D1175B`), deep espresso-plum text (`#28101C`), muted berry secondary (`#6D4257`).
- Semantic colors in every theme: one brand accent, one reward color (XP/gold), streak flame, success, warning, error, plus surface and `onSurface`. Text on any background must reach **4.5:1** contrast (**3:1** for large text).
- Spacing scale: `4, 8, 12, 16, 24, 32`. Nothing outside this scale.
- Radius: `12` for cards, buttons, and fields; `999` for pills and chips. Only these two.
- Type: one font family (`Nunito` bundled in `assets/fonts/`), at most 4 sizes: **title 22**, **section 18**, **body 16**, **caption 13**. Body never below 14.
- Elevation: prefer tonal surfaces and subtle hairline borders over heavy shadows.

## Components (build once, reuse everywhere)
`XpBar`, `StreakFlame`, `QuestScoreCard` (0 to 100), `BigButton`, `GameCard` (semantic accents: `topGlow`, `leftBar`, `halo`), `AppIconBadge`, `StatusPill`, `SectionHeader`, `QuestTile`, `RivalryCard`, `WeeklyPrizeCard`, `WeeklyGoalCard`, `XpHistoryCard`, `ThemeSelectorCard`, `RewardPopup`, `CountdownPill`, `ResponsiveCenter` / `AdaptiveNavShell`, `EmptyState`, `ErrorState`, `OfflineBanner`, `SkeletonBox` / `SkeletonCard` / `SkeletonList`.
If a screen needs a new component, add it to `lib/shared/widgets/` first.

## Screens
- **Student:** Home (4-card executive summary: featured carousel, compact HUD summary, today's blocks, quests + chest + weekly goal), Plan (self-arranged week), Study Session check-in (monotonic timer), Upload proof (`School Worksheet` / `Mentor Worksheet` / `Student Question` + offline queue), Practice Quiz, Arena leaderboard (battle bar + weekly prize), Profile (Quest Score, badges, collapsible XP history, theme/sound, Study Lock parent setup), Game Lock Overlay.
- **Mentor:** Dashboard (activity per student), Review queue (zoomable photos, work-source pill, bonus XP), Students + Subjects, Student detail (adherence heatmap, mock trend, weekly target, final exam score lock, password reset, cascade delete, fallback code), Settings (weekly prize + ETB pot, Double-XP, Question Bank, theme).

## Motion (Flutter)
- Use `flutter_animate` or implicit animations (`AnimatedContainer`, `AnimatedScale`). No custom controllers unless needed.
- Enter animations use ease-out; exits use ease-in. Never ease-in for something appearing.
- Durations: press feedback 100 to 150 ms, state change 200 to 250 ms, reward moments up to 600 ms. Nothing in the main flow over 300 ms.
- Buttons scale to about 0.97 on press and trigger light haptic feedback.
- Animations must be interruptible: a new tap should never wait for an old animation.
- Keep animation off the build hot path: wrap animated parts in small widgets, use `RepaintBoundary` for confetti or flame effects, and test on a low-end Android phone.
- Respect reduced motion: check `MediaQuery.disableAnimations` and skip decorative motion.
- Streak and XP rewards: count-up number, short pop, one burst. No full-screen takeover more than once per session.

## Touch, accessibility, and robustness
- Tap targets at least 48 x 48 dp, with 8 dp between neighbors.
- Every icon-only button has a `Semantics` label or tooltip.
- Support system font scaling up to 1.3x without clipping. Use `Flexible`/`Expanded`, never fixed heights for text.
- Handle bad data: very long names, empty lists, zero XP, offline, upload failure, slow network. Each has a designed state (skeleton, empty state with a next step, retry).
- Respect safe areas and keyboard insets (`SafeArea`, `resizeToAvoidBottomInset`).
- Dark mode, Light mode, and Pinkish mode all work because colors come from `Theme.of(context)` and `context.palette`.

## Copy
- Short, direct, friendly. Say what happens next ("Upload a photo of your solved worksheet"). No lecturing.
- Errors say what went wrong and what to do.
- Celebrate effort, not only results ("5-day streak. Keep it alive").

## Localization
English first. All strings in `lib/core/strings.dart`. Leave room to add Amharic and Afaan Oromo later (text must be able to grow 30% in length).

## Definition of done for any screen
- Uses only theme tokens and shared components.
- Has loading, empty, error, and success states.
- Passes the contrast, tap-target, and font-scale rules above.
- One primary action is obvious in 2 seconds.
- Reviewed against the anti-slop list.
