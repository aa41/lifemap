# HarmonyOS / OpenHarmony Integration Notes

## Current Status
- The app codebase is prepared with platform abstractions for permissions, location, notifications, media, and AI services.
- The local machine has DevEco-related tools (`ohpm`, `hvigorw`) and Flutter config shows `enable-ohos: true`.
- However, the current standard Flutter CLI in this environment does not support `flutter create --platforms=ohos`.

## What This Means
- Android and iOS are first-class generated targets in the repo now.
- HarmonyOS support is prepared at the architecture level, but the concrete HarmonyOS project scaffold must be added with the OpenHarmony Flutter distribution/toolchain.

## Recommended Next Step
1. Standardize on one OpenHarmony Flutter SDK/distribution for the team.
2. Generate or add the HarmonyOS platform directory using that toolchain.
3. Validate plugin compatibility for:
   - location / background location
   - permissions
   - notifications / alarms
   - image picking
4. Keep any unsupported plugins behind service abstractions and swap the implementation only for HarmonyOS.

## Code Areas Already Prepared
- `app/lib/src/core/services.dart`
- `app/lib/src/core/app_state.dart`
- `app/lib/src/pages/root_shell_page.dart`

## Expected Follow-up Work
- Add HarmonyOS platform files
- Wire permission prompts to Harmony-specific capability declarations
- Validate background location lifecycle behavior on-screen-off and background states
- Verify notification/alarm semantics under HarmonyOS restrictions
