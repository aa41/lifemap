# LifeMap Research

## Research Date
- 2026-05-17

## Comparable Product Insights

### Todoist
- Useful references: recurring tasks, reminders, priority handling, daily planning, and calendar-oriented task clarity.
- Product lesson for LifeMap: habits and TODO-like self-discipline entries should stay lightweight and quick to complete, not buried in a dense dashboard.

### TickTick
- Useful references: habit tracker plus calendar plus Pomodoro in one app.
- Product lesson for LifeMap: multi-function products work best when each function remains independently usable while sharing a common daily overview.

### Habitica
- Useful references: gamified habits, dailies, rewards, streak motivation.
- Product lesson for LifeMap: gamification should reinforce consistency and delight. It should not punish users aggressively. LifeMap should borrow reward tone, not heavy RPG complexity.

### Strava
- Useful references: route recording, map-first activity memory, pace/distance visibility.
- Product lesson for LifeMap: running is emotional when route visualization and activity storytelling are clear. A route map belongs prominently in the running module and optionally in the dashboard.

### Day One
- Useful references: journaling with photos, locations, timestamps, and memory preservation.
- Product lesson for LifeMap: photo, note, and location together create a strong memory artifact. LifeMap should combine them in check-ins and daily recap.

### Headspace / Calm
- Useful references: sleep, mindfulness, positive tone, low-friction routines.
- Product lesson for LifeMap: warmth matters. Positive microcopy and calm motion should make the app feel supportive rather than performance-obsessed.

### Sleep Cycle
- Useful references: sleep logging, smart alarm framing, simple sleep quality presentation.
- Product lesson for LifeMap: sleep UI should be easy to log and easy to review. Do not overload the MVP with medical claims.

## Product Strategy Synthesis
- LifeMap should not be a pure TODO app, pure runner app, or pure journal app.
- The differentiator is the "memory map": location, route, habits, sleep, notes, and photos all contribute to a daily island story.
- AI recap should be positioned as the emotional glue across independent modules.

## Map Research

### Feasible Flutter Direction
- `flutter_map` is a pragmatic open-source route for custom map layers, markers, polylines, polygons, and tile sources.
- It fits custom theming better than forcing a closed provider SDK everywhere.
- Custom drawing overlays can be built on top for user doodles, routes, and island-style decorative layers.

### Styling and Custom Themes
- OpenStreetMap tiles alone are not enough for branded, cute game-style visuals.
- Better options for themed maps include providers that support custom styles or MapLibre-compatible styles.
- A plausible MVP path:
  - default: neutral OSM-based theme via external tile provider
  - premium/theme path: custom pastel island style via MapTiler or Stadia-style themed tiles
  - future: full custom illustrated map layer or generated tile overlay

### Free / Low-Cost Possibilities
- OSM public tiles have usage policy limits and are not appropriate as a production app backend by themselves.
- MapTiler and Stadia Maps are better candidates for branded or themed map delivery with configurable styles and free-tier entry points, but exact commercial fit must be rechecked before release.
- MapLibre style compatibility is useful if the team later wants a fully custom visual language.

### Recommendation
- Use `flutter_map` with provider abstraction.
- Keep map style selection in settings.
- Implement overlays for routes, check-ins, and hand-drawn memory marks.
- Treat a fully illustrated "Animal Crossing style" basemap as a premium/future direction unless a compliant provider/style can be secured.

## HarmonyOS / OpenHarmony Research
- Current local Flutter CLI is configured with `enable-ohos: true` and DevEco SDK path, but `flutter create --platforms=android,ios,ohos` is not supported in this standard CLI.
- This means HarmonyOS support cannot honestly be claimed as a first-class default scaffold from vanilla Flutter here.
- Correct approach:
  - build the app with platform abstractions and compatible dependencies
  - archive HarmonyOS integration requirements
  - add the OpenHarmony Flutter scaffold/build files in a dedicated follow-up platform pass

## Permissions and Background Services Research
- Location, notifications, media/photos, and alarm/reminder capability all need a unified permission UX.
- Background location is high-risk across platforms and should be wrapped behind a dedicated tracking service with explicit state and fallbacks.
- Permission explanation modals should be reusable and domain-aware:
  - why the permission matters
  - what feature is blocked without it
  - what happens to the data

## AI Research
- The app should expose `baseUrl`, `apiKey`, and `model` in settings for OpenAI-compatible providers.
- End-of-day recap is text-first and should work with any chat/responses-compatible model.
- Four-panel comic generation should be abstracted as a separate image/comic generation capability because model support, latency, and cost vary across providers.

## Auth and VIP Research
- Guest mode is critical to reduce friction.
- WeChat login is region-appropriate but requires real credentials and callback setup outside MVP code.
- VIP should be additive, not punitive:
  - more AI generations
  - premium visual map themes
  - collectible badges
  - expanded archive or recap styles

## Phase-Two Backend Direction
- Backend should eventually own:
  - account binding
  - secure API key proxying or provider relay
  - cloud backup and sync
  - VIP entitlement
  - push notifications and scheduled recap generation
- For now, preserve interface contracts and document them separately.
