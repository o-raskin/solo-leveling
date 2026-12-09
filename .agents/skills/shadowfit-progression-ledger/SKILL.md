---
name: shadowfit-progression-ledger
description: Use for XP, rank, reward token, penalty debt, exercise progress, cardio progress, quest completion, history rollback, correction, import, or recalculation changes in Solo Leveling.
---

# ShadowFit Progression Ledger

Use for any change that can alter user progression or replayed history.

## Core Rule

Treat progression as a ledger, not isolated counters. If a change writes XP, tokens, progress records, rollback flags, quest completion, penalties, or corrections, inspect both the immediate write path and `ProfileReconciliationService.recalculateLedger`.

## Required Checks

- Read the relevant logic in `ProgressionService` and `ProfileReconciliationService`.
- Confirm whether the change affects:
  - `UserProfile.totalXP`, `currentXP`, `level`, `rankCode`, `rewardTokens`, `penaltyDebt`, `disciplineModifier`.
  - `TrainingCompletion`, `ExerciseSetLog`, `ExerciseProgress`.
  - `CardioSession`, `CardioProgress`.
  - `DailyQuestCompletion`, `PenaltyReport`, `RewardRedemption`, `ActivityLog`.
  - history rollback and correction behavior.
- Preserve replay determinism: recalculation from stored history should produce the same current profile/progress.
- Check reverted records are excluded everywhere they should be excluded.
- Do not add new XP/token sources without an `ActivityLog` entry unless deliberately internal.

## Reference

Read `references/ledger-invariants.md` when changing replay, rollback, correction, scheduled quests, penalties, or import/recalculate behavior.

## Tests

Add or update focused tests in `solo-levelingTests/solo_levelingTests.swift` for:

- Same action before and after recalculation.
- Reverted records not contributing to totals.
- Week-boundary behavior for scheduled training/cardio quests.
- Legacy cardio records when touching cardio replay.
- Penalty debt and discipline modifier settlement.

## Parallel Use

- Treat `Domain/ProgressionService.swift` and `Domain/ProfileReconciliationService.swift` as one single-writer ledger scope.
- Explorers may inspect ledger invariants and replay paths read-only.
- Workers touching XP, tokens, rollback, progress, or replay must own the ledger scope and coordinate test ownership.

Run:

```sh
xcodebuild test -project solo-leveling.xcodeproj -scheme solo-leveling -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:solo-levelingTests
```
