---
name: shadowfit-cardio
description: Use for cardio protocol, hike/running/treadmill/cycling/walking logging, Garmin-like metrics, weekly cardio target, cardio progress, or cardio formulas in Solo Leveling.
---

# ShadowFit Cardio

Use for cardio logging, scoring, and progress UI.

## Active Areas

- UI: `TrainingView`, `CardioProgressionView`, `CardioLogView`, `CardioCompletionReportView`.
- Domain: `CardioSession`, `CardioProgress`, `CardioScoringInput`, `CardioXPResult`, cardio functions in `ProgressionService`.

## Rules

- Treat activity types separately unless product intent says otherwise.
- Running/treadmill should prioritize distance, pace, duration, heart rate, and calories.
- Hiking should prioritize distance, total ascent, duration, calories, and perceived effort; ascent should affect effort/progress.
- Weekly target qualification must stay explicit; short sessions can earn mastery without weekly credit.
- Keep `scoringVersion < 2` behavior backward compatible.
- When adding a cardio field, update save path, result sheet, progress display, export/import if persisted, and tests.
- On result screens, clear focused inputs before showing modal content and provide keyboard dismissal for text fields.

## Tests

Cover:

- Speed and pace calculations.
- Weekly target count including reverted and short sessions.
- Per-activity mastery and PR bonuses.
- Legacy cardio replay.
- Running and treadmill remaining separate unless intentionally changed.

## Parallel Use

- Explorers may audit cardio fields, formulas, and replay call sites.
- Workers touching cardio scoring share the ledger scope with `ProgressionService` and `ProfileReconciliationService`.
- UI-only cardio work can be separate only if no persisted fields or XP formulas change.
