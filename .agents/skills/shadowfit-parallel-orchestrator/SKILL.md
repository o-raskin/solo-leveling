---
name: shadowfit-parallel-orchestrator
description: Use when Solo Leveling work should use multiple subagents, parallel explorers, parallel workers, or split implementation across independent scopes.
---

# ShadowFit Parallel Orchestrator

Use before spawning subagents or splitting work.

## Workflow

1. Run change intake first.
2. Decide the local critical-path task before delegating.
3. Use explorers for read-only mapping, risk checks, and test suggestions.
4. Use workers only with explicit ownership and a disjoint write scope.
5. Keep one orchestrator responsible for integration, final diff review, and validation.

## Roles

- **Explorer**: read-only. May inspect files, run searches, map risks, and propose tests. Must not edit.
- **Worker**: may edit only assigned files/modules. If another scope is needed, stop and hand back.
- **Verifier**: reviews returned changes for scope, active target membership, behavior risks, and tests.

## Single-Writer Scopes

Assign exactly one owner for:

- `ContentView.swift`
- `Item.swift`
- `solo-levelingTests/solo_levelingTests.swift`
- `solo-leveling.xcodeproj/project.pbxproj`
- `solo_levelingApp.swift`
- `AppCore/ShadowFitModelContainer.swift`
- `AGENTS.md`
- `.agents/skills/**`

Treat `Domain/ProgressionService.swift` and `Domain/ProfileReconciliationService.swift` as one ledger scope.

## Handoff Format

Require each subagent to return:

- assigned scope and files touched or inspected;
- relevant skills used;
- behavior changed or confirmed unchanged;
- tests run or recommended;
- risks and follow-up needed.

## Validation

The orchestrator owns `git diff --check`, skill validation when skills change, and the selected Xcode regression command.
