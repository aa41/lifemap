# SPEC

## Stack
- Flutter stable 3.41.x
- Dart 3.11.x
- State management: `flutter_riverpod`
- Routing: `go_router`
- Persistence: `shared_preferences` + local JSON serialization for MVP
- Maps: `flutter_map`
- Permissions/services: `permission_handler`, `geolocator`, `flutter_local_notifications`, `image_picker`
- Motion/UI: `flutter_animate`, `animal_island_ui_flutter`
- i18n: `flutter_localizations`, `intl`
- Networking: `dio`

## Platform Scope
- First-class project scaffolds: Android, iOS
- Prepared and documented target: HarmonyOS / OpenHarmony
- Current local Flutter CLI does not accept `ohos` in `flutter create`; HarmonyOS integration must be added via the OpenHarmony Flutter distribution/tooling after base app scaffold is created

## Host Needs
- Flutter SDK
- Android SDK / Xcode already present on this machine
- DevEco Studio tools detected (`ohpm`, `hvigorw`)
- OpenHarmony Flutter scaffold/runtime still requires an explicit integration step for buildable HarmonyOS packaging

## Source Boundaries
- `app/` Flutter project root
- `docs/` research and phase-two API notes
- `skill/flutter-animal-island-ui/` project-local UI skill reference
- `reference/animal_island_ui_flutter/` upstream visual reference clone

## Architecture
- Feature-first folders under `lib/features/*`
- Shared design, services, models, navigation, storage under `lib/core/*`
- Repositories are local-first and interface-driven
- External systems must be behind service interfaces:
  - AI provider
  - location tracking
  - notifications/alarm
  - auth providers
  - media picker

## Domain Model
- `Habit`
- `HabitLog`
- `CheckInEntry`
- `RunSession`
- `SleepEntry`
- `DiaryNote`
- `PhotoMoment`
- `DailyRecap`
- `VipPlan`
- `AppSettings`
- `PermissionRequestState`
- `AuthSession`

## UI Contract
- Always start from `buildAnimalIslandTheme(...)`
- Reuse `AnimalCard`, `AnimalButton`, `AnimalBadge`, `AnimalModal`, `AnimalTabs`, `AnimalDivider`, `AnimalStatusView`
- New widgets must inherit the same token system: warm text, rounded pills, soft 3D shadows, cozy gradients, day/night parity
- No flat default Material app bars, cards, chips, or dialogs

## UI / Design Applicability
- UI flow is required for this project.
- Primary visual reference is the cloned `reference/animal_island_ui_flutter/` package and the copied `skill/flutter-animal-island-ui/` bundle.
- The app is not allowed to drift into generic productivity SaaS visuals.
- Required design outcomes before build acceptance:
  - island-style hero atmosphere on the main landing surface
  - warm day/night dual-theme parity
  - modular cards and navigation that remain readable on narrow mobile screens
  - custom map, recap, and module cards that still read as part of the Animal Island system

## Commands
- `flutter pub get`
- `flutter analyze`
- `flutter test`
- `flutter run -d android`
- `flutter run -d ios`

## Test Strategy
- Widget smoke tests for dashboard and navigation shell
- Pure Dart tests for AI prompt assembly, settings persistence, and domain transformations
- Manual visual pass across narrow mobile layouts

## Privacy and Security
- API key stored locally for MVP only; settings UI must disclose this
- No silent location collection before permission
- Background tracking requires explicit user opt-in and visible state
- WeChat login remains stubbed until valid credentials and platform callback config exist

## Risks
- HarmonyOS build path is non-standard in current Flutter CLI
- Background location behavior varies by platform and may require native adjustments beyond package defaults
- AI comic generation cost and latency may be high for direct-device invocation
- WeChat login requires real app registration and platform config outside repo

## Success Criteria
- App builds and analyzes cleanly on Android/iOS scaffold
- Core screens are connected and demoable
- Local-first flows work without backend
- Docs clearly archive deferred backend and platform integration work

## Open Questions
- Whether to use raw OpenAI-compatible settings only, or multiple providers with typed presets
- Whether to persist local data in `Hive/Isar` later once phase-two sync starts

## Agent Runtime Contract
- Job: build a high-polish Flutter MVP with strict Animal Island visual constraints and modular life-logging features
- Tools/permissions: filesystem, Flutter CLI, network for docs/dependencies, local build/test commands
- Approval points: none required for current scope; proceed autonomously unless blocked by host/toolchain limits
- Prompts/skills/context: must use `dev-agent` flow and `flutter-animal-island-ui` references
- Memory/checkpoints: document decisions in `.dev-agent/` and `docs/`; keep source of truth in repo
- Evals: `flutter analyze`, `flutter test`, basic run/build checks where possible
- Failure recovery: if a platform capability is unavailable, preserve abstraction and document exact blocker plus next integration step
