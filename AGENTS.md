# AGENTS.md

## Purpose

This file is durable guidance for Codex agents working in this repository. Keep it practical and update it when repeated mistakes or review feedback show that future agents need stronger local rules.

## Project Snapshot

- App: SwiftUI + SwiftData iOS fitness/RPG tracker named Solo Leveling.
- Project: `solo-leveling.xcodeproj`
- Scheme: `solo-leveling`
- Targets reported by `xcodebuild -list`: `solo-leveling`, `solo-levelingTests`, `solo-levelingUITests`, `RestTimerLiveActivityExtension`
- Main persistence: SwiftData model container named `ShadowFitTrainingV2`, built by `solo-leveling/AppCore/ShadowFitModelContainer.swift`.
- Package managers: no Swift Package, CocoaPods, or Carthage manifests are present.

## Active Code Map

Start with these files for production behavior:

- `solo-leveling/ContentView.swift`: app shell only: `RootTabView` (iOS 26 `Tab` API, resume-workout bottom accessory, toasts) and `WorkoutSessionContainer` (full-screen workout cover).
- `solo-leveling/Features/<Area>/`: active screens. `Dashboard/`, `Training/` (program map, `TrainingDetailView` workout session + its logic, workout components, mastery, metric editor, completion report), `Cardio/`, `Quests/`, `History/` (timeline, rollback, strength corrections), `Profile/`, `Rewards/`, `Status/` (penalty and rest-day sheets), `Progression/` (rank ladder).
- `solo-leveling/Item.swift`: active SwiftData model declarations.
- `solo-leveling/AppCore/`: app-wide infrastructure: notifications, haptics (`HapticFeedback`, user toggle), `AppRouter` (tabs + active workout), `TrainingDraftStore` (drafts + session clock), SwiftData container creation.
- `solo-leveling/Domain/`: progression, scoring, ledger reconciliation, `DailyQuestService` (quest cadence/completion), `HunterInsights` (streaks, weekly activity, derived stats), nutrition, and domain DTO logic.
- `solo-leveling/Data/`: active seed-data and local persistence setup helpers.
- `solo-leveling/DesignSystem/`: `AppTheme` tokens/typography/backdrop, `HunterComponents` (panels, buttons, rings, chips, tiles, toasts, result cards), `RankVisuals` (hex rank emblem/chips), `NavigationChrome` (root/detail screen chrome).
- `solo-leveling/solo_levelingApp.swift`: app entry point and app-level dependency wiring. The `-ui-testing` launch argument swaps in a fresh in-memory store and clears drafts.
- `solo-levelingTests/*.swift`: split Swift Testing coverage for scoring, progression, export/import, reminders, rollback, cardio, quests, and persistence helpers.
- `solo-levelingUITests/`: XCTest UI tests: tab smoke, export, rewards, inline exercise actions, a full workout through the set dock, quest completion, and a screenshot audit (`SHADOWFIT_SCREENSHOT_DIR`).

Important project-file reality:

- The app target uses file-system synchronized groups.
- `solo-leveling/Views`, `solo-leveling/Models`, `solo-leveling/Services`, `solo-leveling/Components`, and `solo-leveling/Design` exist in the repo but are currently excluded from the `solo-leveling` target in `project.pbxproj`.
- Do not assume those split folders affect production behavior. Treat them as stale or inactive unless the task explicitly changes target membership or migrates code back into them.
- `RestTimerLiveActivityExtension/` is an active extension target. Shared activity attributes are compiled into the extension; verify source membership before changing the app-side duplicate under `AppCore/`.

## Common Commands

List targets and schemes:

```sh
xcodebuild -list -project solo-leveling.xcodeproj
```

Run focused unit tests:

```sh
scripts/run_regression_baseline.sh
```

Run the full test suite:

```sh
xcodebuild test -project solo-leveling.xcodeproj -scheme solo-leveling -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

If the simulator name is unavailable, list devices and rerun with an explicit UUID:

```sh
xcrun simctl list devices available
xcodebuild test -project solo-leveling.xcodeproj -scheme solo-leveling -destination 'platform=iOS Simulator,id=<DEVICE_UUID>' -only-testing:solo-levelingTests
```

For docs-only changes, use lightweight validation:

```sh
git diff --check
scripts/validate_skills.sh
xcodebuild -list -project solo-leveling.xcodeproj
```

If CoreSimulator errors occur, report them separately from code failures. Do not treat simulator service failures as test failures unless the build/test output shows a real compile or assertion error.

## Working Rules

- Use `rg` for search and `rg --files` for file discovery.
- Use `apply_patch` for manual file edits.
- Keep edits tightly scoped. This repo has large active files with coupled behavior.
- Do not revert unrelated dirty files or user changes.
- Do not use destructive git commands such as `git reset --hard` or `git checkout --` unless explicitly requested.
- Prefer ASCII in new files unless an edited file already uses non-ASCII for a clear reason.
- Add concise comments only where they clarify non-obvious logic.
- Do not add production dependencies or package manager files without explicit user approval.

## Parallel Agent Rules

- Use `shadowfit-parallel-orchestrator` when the user asks for subagents, delegation, or parallel work.
- Explorers are read-only and should return findings, risks, file paths, and recommended tests.
- Workers need one explicit write scope. If they need another scope, they must stop and hand back to the orchestrator.
- Single-writer scopes include `ContentView.swift`, each `Features/<Area>/` folder, `DesignSystem/**`, `Item.swift`, each individual test file, `project.pbxproj`, `solo_levelingApp.swift`, `AppCore/ShadowFitModelContainer.swift`, `AGENTS.md`, and `.agents/skills/**`.
- Treat `Domain/ProgressionService.swift` and `Domain/ProfileReconciliationService.swift` as one ledger scope.
- One orchestrator owns final integration, `git diff --check`, skill validation, and selected regression tests.

## SwiftUI And Design Rules

- Follow the "Hunter System" visual language: deep navy backdrop (`shadowFitBackground()`), system-window panels (`hunterPanel(tint:emphasis:)`, `.hero` adds HUD corner brackets), cyan/blue/purple mana accents, orange strength, gold rewards, uppercase expanded HUD labels (`Font.hudCaption`/`hudFootnote`), rounded monospaced metrics (`Font.metric`), and `AppTheme.Radius` (8 chip, 10 tile, 14 panel, 18 hero).
- Reuse `DesignSystem/` components before adding new ones: `SectionHeader`, `SystemLabel`, `IconBadge`, `PillView`, `RewardChip`, `StatTile`, `InlineMetric`, `DetailRow`, `HunterProgressBar`, `ProgressRing`, `SegmentPips`, `PrimaryActionButton`, `SecondaryActionButton`, `CircleIconButton`, `RankEmblem`/`RankChip`, result cards, and `SystemToastCenter` toasts for non-blocking feedback.
- Root tabs use `hunterRootScreen(title:subtitle:)` (native large titles); pushed/modal screens use `hunterDetailScreen(title:)`. Keep screen titles stable: UI tests look them up.
- Do not introduce a separate visual system for one feature.
- Avoid nested cards unless the existing pattern already does it for that component.
- Keep operational screens dense and usable; avoid landing-page or marketing-style layouts.
- For swipe menus, history rows, training cards, and result sheets, preserve existing interaction style and alignment.
- Ensure text fits on mobile and desktop simulator sizes; prefer concise labels over explanatory copy in the UI.

## Data And Domain Rules

- SwiftData models used by the active app live in `Item.swift` and must be registered in `ShadowFitModelContainerFactory.schema`.
- Any model/schema change needs a migration/backward-compatibility review. Existing local user data matters.
- Progression, XP, rank, exercise aliasing, cardio scoring, quest completion, rollback, and profile reconciliation are tightly coupled. When changing one, inspect the related replay/recalculation paths.
- Exercise identity should use existing canonicalization helpers such as `exerciseProgressKey` / `canonicalExerciseName`; do not compare raw exercise names when progress continuity matters.
- Strength changes should preserve `ExerciseProgress`, `TrainingCompletion`, `ExerciseSetLog`, and history correction behavior.
- Cardio changes should preserve `CardioSession`, `CardioProgress`, weekly target qualification, and rollback/replay behavior.
- Daily quest changes should preserve cadence rules and grouped category behavior.
- Export/import changes should preserve versioned payload decoding and backward compatibility.
- Never hardcode API keys or call external AI APIs directly from the iOS app. Existing TODO guidance says food photo analysis must go through a backend endpoint.

## Testing Expectations

- Add or update focused files under `solo-levelingTests/` for scoring, progression, canonicalization, seed logic, reminders, export/import, rollback, reconciliation, and cardio changes.
- Run `scripts/run_regression_baseline.sh` after logic changes. Set `RUN_UI_TESTS=1` when the change affects navigation, file import/export UI, or critical interaction flows.
- Use UI tests only when changing user-visible navigation, file exporter/importer behavior, or flows that unit tests cannot cover. UI tests launch with `-ui-testing` (in-memory store) and must not depend on prior simulator data; reach offscreen controls with the `scrollIntoView` helper.
- For pure UI styling changes, run at least a build or focused test when feasible.
- After any logic change, run the focused unit test command before final response.
- If tests cannot run because of environment problems, include the exact command and the blocker in the final response.

## Review Checklist Before Final Response

- Confirm whether edited files are active in the app target.
- Check `git diff --check`.
- Run relevant tests or explain why they could not run.
- Inspect for regressions in rollback/replay, SwiftData schema registration, and user-visible history/export behavior when touched.
- Summarize changed files and verification commands in the final response.

## Codex Guidance Maintenance

- Keep this file under the default Codex project-instruction budget; do not turn it into full architecture documentation.
- Add rules only when they prevent repeated mistakes or encode stable repo workflow.
- Specialized repeatable workflows live in `.agents/skills`; use those repo skills for domain-specific checks instead of bloating this file.
