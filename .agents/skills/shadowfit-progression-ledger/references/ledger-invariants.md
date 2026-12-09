# Ledger Invariants

Use this reference when editing progression, rollback, corrections, import, or recalculation.

## Profile State

- Positive XP increments `totalXP` and `currentXP`; negative XP must not reduce `totalXP`.
- `rankCode` derives from `level`; do not persist a rank that disagrees with `ProgressionService.rankCode(for:)`.
- Reward tokens cannot go below zero.
- Penalty debt is capped by existing logic and is paid by training reward tokens before tokens are awarded.
- Discipline modifier decreases on penalties and recovers through training settlement.

## Replay Order

- Timeline order matters: training, cardio, and quests apply before penalties and redemptions at the same timestamp.
- Reverted training, cardio, quest, penalty, and reward records must not contribute.
- Corrections should update stored logs and write correction activity, then recalculate.
- Rollback should mark source records/logs reverted and write a reversal/correction log rather than deleting history.

## Strength

- Exercise identity must use `ProgressionService.exerciseProgressKey(for:)`.
- Visible names should use `canonicalExerciseName(for:)`.
- `ExerciseProgress` is rebuilt from non-reverted `TrainingCompletion` and `ExerciseSetLog`.
- If planned/current weight or duration behavior changes, check both live training completion and recalculation from logs.

## Cardio

- Cardio progress is per normalized cardio type.
- `scoringVersion < 2` is legacy and must keep stored reward behavior.
- A cardio session counts toward weekly target only when the scoring rules say it qualifies.
- Cardio mastery XP contributes to progress records; account XP currently uses session plus progression bonus.

## Quests

- Scheduled mandatory training quest should complete once per qualifying week.
- Daily and weekly quest cadence must not double-award on repeated screen appearances.
- Grouped categories must use `canonicalQuestCategory`.

## Export/Import

- Imported progress must not create duplicate canonical exercise records.
- Unsupported export versions must fail clearly.
- Import should preserve backward-compatible optional fields and write an activity log.
