---
name: shadowfit-test-architect
description: Use when adding Solo Leveling features or fixing bugs to design regression tests, choose unit vs UI tests, create acceptance scenarios, and run appropriate Xcode commands.
---

# ShadowFit Test Architect

Use to decide and run the right regression coverage.

## Current Baseline

- Unit tests live in `solo-levelingTests/solo_levelingTests.swift` and cover progression math, exercise aliases, cardio, quests, penalties, reminders, export compatibility, rewards, seed data, nutrition, and SwiftData container creation.
- UI tests are sparse and mostly smoke/file-export coverage.
- CI and the local baseline script use `scripts/run_regression_baseline.sh`. No `.xctestplan`, SwiftLint, SwiftFormat, or package manifest is present.

## Test Selection

- Pure progression/scoring/canonicalization: add Swift Testing unit tests.
- SwiftData replay/import/export/reset: add unit tests where possible; use UI tests for file picker/exporter behavior.
- Gestures, sheets, keyboards, navigation: prefer UI tests or manual simulator verification if automation hooks are absent.
- Visual-only polish: at least build; add UI test only for user-critical flows.

## Commands

Run baseline with:

```sh
scripts/run_regression_baseline.sh
```

Or directly:

```sh
xcodebuild test -project solo-leveling.xcodeproj -scheme solo-leveling -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:solo-levelingTests
```

If simulator lookup fails, run:

```sh
xcrun simctl list devices available
```

Then rerun with `platform=iOS Simulator,id=<UUID>`.

## Acceptance Scenarios

For every bug fix, write the scenario as:

- Given existing state.
- When the user action or replay happens.
- Then visible UI and persisted ledger state match.
- Then recalculation/export/import does not change the expected state.

## Parallel Use

- `solo-levelingTests/solo_levelingTests.swift` is single-writer by default.
- Other workers should return test scenarios in handoff instead of editing the monolithic test file concurrently.
- A verifier or test owner consolidates scenarios and runs the final command.
