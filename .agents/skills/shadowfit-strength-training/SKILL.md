---
name: shadowfit-strength-training
description: Use for strength protocols, exercise cards, planned/current metrics, weight/duration/reps editing, set logs, rest timer, exercise aliases, or exercise progress in Solo Leveling.
---

# ShadowFit Strength Training

Use for all strength-session and exercise-progress work.

## Active Areas

- UI/session state: `TrainingView`, `TrainingDetailView`, `ExerciseExecutionCardView`, metric edit sheet, rest timer in `ContentView.swift`.
- Domain logic: `TrainingExercise`, `ExerciseProgress`, `TrainingCompletion`, `ExerciseSetLog`, and `Domain/ProgressionService.swift`.

## Rules

- Never compare raw exercise names for progress continuity; use `exerciseProgressKey(for:)`.
- Keep visible names canonical with `canonicalExerciseName(for:)`.
- Planned field rule: show the higher of current real progress and initial plan; if current is lower, preserve plan.
- In-session current metrics live in `ExerciseExecutionState` until protocol completion.
- Weight decreases during training are user edits, not XP scaling.
- Weight increases should compare to progress baseline, not merely to an edited draft.
- Duration-only exercises must open duration editing, not weight editing.
- Mixed weighted-duration exercises should expose both relevant inputs.
- Set logs are the source for replay and corrections; if completion logic changes, update recalculation logic too.

## Alias Audit

Run `scripts/audit_exercise_aliases.sh` when changing seeded exercises, canonical names, or alias logic. Add tests for same-exercise aliases and distinct variations.

## Tests

Cover:

- Planned/current metric display precedence.
- Alias progress reused across sessions.
- Distinct exercises remaining distinct.
- Duration-only and weight+duration editor selection.
- Recalculation after completing and after correcting a strength history entry.

## Parallel Use

- Explorers may audit aliases, seeded exercises, metric editor routing, and set-log replay.
- Workers touching strength scoring or replay share the ledger scope.
- UI-only strength card work can be separate only if `ContentView.swift` has a single owner.
