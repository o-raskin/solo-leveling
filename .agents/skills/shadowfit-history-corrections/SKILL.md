---
name: shadowfit-history-corrections
description: Use for history rows, activity logs, rollback, reverted records, strength correction sheets, calendar history, swipe actions, or user-visible audit behavior.
---

# ShadowFit History Corrections

Use for history, rollback, and correction flows.

## Active Areas

- UI: history list, details, correction sheets, calendar log, swipe actions.
- Models: `ActivityLog`, `TrainingCompletion`, `CardioSession`, `ExerciseSetLog`.
- Domain: `ProfileReconciliationService`.

## Rules

- Rollback must mark records reverted and then recalculate ledger state.
- Correction must preserve a reversible snapshot where supported.
- Reverted records must not contribute to weekly targets, XP, tokens, or progress.
- Swipe actions must reveal only by the correct gesture and keep one active menu.
- User-visible history should explain destructive or irreversible actions before commit.

## Parallel Use

- Explorers may map history entry sources and rollback paths.
- Workers touching rollback/correction share ledger scope.
- UI-only history row styling can be separate only if no domain state changes are needed.

## Tests

Cover rollback exclusion, correction replay, reverted cardio/strength effects, and activity-log consistency.
