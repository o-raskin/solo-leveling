---
name: shadowfit-profile-goals
description: Use for UserProfile, profile screen, rank/profile presentation, user goals, onboarding state, reset, demo data, or future body/fitness preference fields.
---

# ShadowFit Profile Goals

Use for account-level profile and goals.

## Active Areas

- Model: `UserProfile`.
- UI: profile, rank, reminder settings, export/import/reset flows.
- Domain: level/rank/progression helpers and ledger reconciliation.

## Rules

- `totalXP`, `currentXP`, `level`, and `rankCode` must stay consistent.
- Reset/import must leave the app seedable and user-visible state coherent.
- New profile fields require schema and migration review.
- Rank display should use total XP derived progress, not stale local counters.

## Parallel Use

- Explorers may map profile state dependencies and reset/import effects.
- Workers touching profile counters share ledger scope.
- UI profile polish can be separate if it does not alter persistence.

## Tests

Cover rank mapping, profile recalculation, reset/import behavior, and new optional profile fields.
