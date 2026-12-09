---
name: shadowfit-change-intake
description: Use before significant Solo Leveling code changes, regressions, refactors, or reviews to identify active target files, dirty worktree scope, impacted domain flows, and required validation.
---

# ShadowFit Change Intake

Use this as the first pass for non-trivial work in this repo.

## Ground Truth

- Active app behavior currently spans `ContentView.swift` for large SwiftUI flows, `Item.swift` for SwiftData model declarations, and active split modules under `AppCore/`, `Domain/`, `Data/`, and `DesignSystem/`.
- `solo-leveling/Views`, `Models`, `Services`, `Components`, and `Design` exist but are excluded from the app target in `project.pbxproj`; do not edit them for production behavior unless target membership is part of the task.
- `RestTimerLiveActivityExtension/` and `Shared/` exist, but no extension target is listed by `xcodebuild -list`; verify before assuming they build.
- The repo often has unrelated dirty files. Read diffs before touching dirty files and never revert unrelated changes.

## Intake Steps

1. Run or inspect:
   - `git status --short`
   - `rg --files`
   - `xcodebuild -list -project solo-leveling.xcodeproj`
2. Locate active symbols with `rg`, not by guessing from folder names.
3. Classify the change:
   - **Domain logic**: XP, rank, progression, quests, cardio, history, rollback, export/import.
   - **Persistence**: SwiftData models, schema, seed data, import/export, reset.
   - **Interaction UI**: swipe menus, sheets, keyboards, gestures, navigation.
   - **Visual UI**: layout, typography, cards, dashboard/profile/training polish.
   - **Architecture**: moving code, target membership, shared services.
4. Trigger the matching ShadowFit skill before editing.

## Validation Defaults

- Logic changes: `scripts/run_regression_baseline.sh`.
- User-visible flow changes: build plus relevant UI test or manual simulator check.
- Docs/skill-only changes: `git diff --check` and file structure validation.
- Always report exact commands and any simulator/environment blocker.

## Parallel Use

- Use `shadowfit-parallel-orchestrator` before spawning multiple agents.
- Intake should identify hot files, domain scopes, and which files must stay single-writer.
- Explorers can run intake read-only; workers should receive the resulting scope before editing.
