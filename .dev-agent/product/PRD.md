# PRD

## Objective
Deliver a mobile app called LifeMap that transforms daily self-tracking into a warm, game-like island experience. Users log where they went, what they completed, how they moved, how they slept, what they noted, and what they photographed; the app turns those fragments into a daily memory map and AI-powered encouragement.

## Target Users
- Young adults who want self-discipline but dislike severe productivity aesthetics
- Users already using habits, running, sleep, journaling, or check-in apps separately
- Emotion-driven users who respond to cute feedback loops, memory preservation, and lightweight gamification

## Product Outcomes
- Daily logging feels fast and emotionally rewarding
- Core life data is captured in one coherent place without feature coupling
- The app produces a "today on your island" feeling through summary, visuals, and progression

## Information Architecture
- Splash / entry
- Auth gateway: Guest, WeChat, VIP teaser
- Home island dashboard
- Habits
- Check-ins
- Running
- Sleep
- Notes
- Photo diary
- AI recap
- Settings

## Core Feature Rules

### Dashboard
- Shows today's island greeting, streaks, route summary, sleep summary, note/photo entry points, and recap CTA
- Default landing module is user-configurable in settings

### Habits
- Supports daily habit cards with completion toggle, notes, streaks, and lightweight reward feedback
- Habit templates should be seedable

### Check-ins
- Supports manual and current-location check-ins
- Supports one or more photos per check-in
- Supports mood and tags

### Running
- Supports activity start/pause/stop
- Displays elapsed time, distance, pace estimate, and route polyline
- Must retain route in foreground and be architected for background updates

### Sleep
- Supports bedtime, wake time, naps, sleep quality, and nightly notes
- Allows quick logging and simple trend cards

### Notes
- Supports freeform daily notes with optional mood tags
- Multiple notes per day allowed

### Photo Diary & Comic
- Allows multiple daily photos
- Supports AI four-panel comic generation with selectable styles such as Japanese manga, American comic, watercolor memory, island postcard
- Comic generation depends on configured AI settings

### AI Recap
- Summarizes today's logs into a kind, positive, slightly game-like memory recap
- Output tone should be warm, encouraging, youthful, and memorable
- User can regenerate recap with another tone/style

### Settings
- Supports language, theme, default home page, AI provider config, map theme choice, permission diagnostics, and VIP center

### Auth
- Guest mode must always be available
- WeChat login remains visible with a clear "setup required" state until real app credentials are provided

### VIP
- VIP should increase delight and creation power rather than gating basic capture
- Candidate benefits:
  - more comic generations per day
  - premium map themes
  - advanced recap styles
  - extended archive decorations and badges

## Permissions and Privacy
- Explain need before each critical permission via modal
- Required permissions: location, background location capability guidance, notifications, photo/media access, alarms/reminders where supported
- Local-first storage by default
- AI requests only send user content required for selected action

## States and Errors
- Each module needs empty/loading/error/populated states
- Missing permission states must have rationale and recovery action
- AI configuration missing state must be explicit and non-blocking for non-AI features

## Monetization
- Freemium
- Core logging remains free
- VIP focuses on cosmetic, AI generation depth, and premium atmosphere

## Non-Goals
- Social network
- Team productivity workspace
- Real-time cloud sync in MVP
- Backend billing in MVP

## Acceptance Criteria
- No core screen should visually regress into default Material look
- No layout overflow on common mobile widths
- All modules can be opened and used independently
- Default home page preference persists across relaunch
- zh-Hans, zh-Hant, and en are complete for app-owned strings
- App can run on Android and iOS scaffold; HarmonyOS path is documented and source-compatible abstraction is preserved

## Success Metrics
- First-session completion of one record in under 2 minutes
- At least one daily recap generation path available when AI is configured
- At least one repeat interaction loop from dashboard into another module and back
