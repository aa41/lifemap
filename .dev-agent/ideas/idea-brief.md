# LifeMap

## Problem Statement
How might we create a warm, Animal Crossing-inspired life logging app that turns check-ins, movement, sleep, habits, notes, and photos into a playable personal memory map instead of a cold utility dashboard?

## Recommended Direction
Build a mobile-first Flutter app centered on a "life map" home experience: a cozy island-style dashboard that lets users quickly enter independent daily records, view route and location traces, and receive an AI-generated end-of-day encouragement recap in a gentle game-like tone.

The MVP should prioritize UI quality and a coherent emotional loop over backend complexity. Core data can be local-first with mock service contracts for future backend integration. The product should feel like an island journal and habit companion rather than a generic productivity app. Each feature stays modular: location check-ins, running, sleep, habits, notes, photos, AI recap, and settings should all be separately accessible and separately evolvable.

## Requirement Attribution
| Source | Input / Inference | Decision | Status |
|---|---|---|---|
| User-stated | Clone `animal_island_ui_flutter`, copy its skill, and strictly follow its UI structure | Use `animal_island_ui_flutter` as package dependency and project-local skill; all custom UI must remain within its token/component language | accepted |
| User-stated | Build Flutter app for Android, iOS, HarmonyOS | Android/iOS first-class in project scaffold; HarmonyOS support documented and prepared through platform abstraction plus follow-up OpenHarmony scaffold step | accepted |
| User-stated | Support Simplified Chinese, Traditional Chinese, English | Add complete `intl` localization for all app-facing strings from day one | accepted |
| User-stated | Research comparable apps and map solutions, save to `docs/` | Produce research docs before or alongside implementation | accepted |
| User-stated | Use OpenAI or similar model to summarize daily records positively and warmly | Add AI recap module and configurable AI settings (`baseUrl`, `apiKey`, `model`, style options) | accepted |
| User-stated | Feature modules must be decoupled; settings supports default home page | Use modular feature folders and persisted app preferences | accepted |
| User-stated | Support multi-photo check-in and generate four-panel comic in multiple styles | Add photo diary + AI comic pipeline UI with style presets and service abstraction | accepted |
| User-stated | Support custom map drawing, permissions, modal rationale, background location | Build a unified permission/service layer and map interaction UI | accepted |
| User-stated | Support WeChat login, guest access, VIP | Add auth shell with guest mode, planned WeChat adapter, and soft-conversion VIP system | accepted |
| Agent inference | Greenfield scope is too large for real backend in one slice | Implement local-first repository layer with archived API contracts in docs for phase two | validate |
| Agent inference | Standard Flutter SDK here does not generate `ohos` directly | Keep HarmonyOS support as prepared target requiring OpenHarmony Flutter scaffold/toolchain step | accepted |
| Product decision | MVP should favor delightful, cohesive UI and reliable local flows over full server integration | Use seeded/mock data, local persistence, service abstractions, and stable demoable flows | accepted |

## Key Assumptions to Validate
- [ ] Users will value an emotional "life recap" more than raw metrics alone. Test via the first recap interaction and retention around recap views.
- [ ] A modular home with configurable default tab is more useful than one giant unified timeline. Test via navigation usage and default-page changes.
- [ ] Local-first capture is sufficient for MVP while backend contracts remain deferred. Validate by ensuring all core flows work offline except AI calls.
- [ ] The Animal Crossing-inspired visual language improves affinity without hurting clarity. Validate with UI pass and usability review.

## MVP Scope
Included:
- Guest entry plus placeholder WeChat login option and VIP discovery flows
- Independent modules for dashboard, habits, check-ins, running tracks, sleep, notes, daily photos, AI recap, settings
- Local persistence for records and preferences
- Map-based location memory with route and custom doodle overlays
- Permission rationale modals and centralized runtime permission handling
- AI settings and AI-generated daily encouragement/comic workflows via configurable endpoint
- Full zh-Hans / zh-Hant / en localization

Deferred from MVP:
- Real backend auth/session
- Real server sync/conflict resolution
- Payment/receipt validation
- Production-grade WeChat app registration and callback secrets
- Production-ready HarmonyOS packaging/signing

## Not Doing (and Why)
- Full social feed and friend graph — not required to validate the core "personal life map" experience.
- Complex team habit collaboration — would couple modules and distract from the personal memory loop.
- Production billing backend — VIP can be positioned now, but real monetization plumbing belongs to the second phase.

## Open Questions
- Which exact HarmonyOS Flutter distribution should the project standardize on for CI and packaging?
- Should daily AI recap run automatically on schedule or only on explicit user action in MVP?
- Should multi-photo comic generation happen entirely through one multimodal prompt, or through a server proxy later for rate-limit/cost control?
