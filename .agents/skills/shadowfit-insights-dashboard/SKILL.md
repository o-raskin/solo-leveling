---
name: shadowfit-insights-dashboard
description: Use for dashboard summaries, weekly progress cards, streaks, PR or trend cards, cross-domain insights, rank blocks, or growing-data dashboard performance.
---

# ShadowFit Insights Dashboard

Use for dashboard and insight surfaces.

## Active Areas

- UI: `DashboardView`, rank progression, weekly strength/cardio summaries, progress entry points.
- Domain: weekly progress helpers in `ProgressionService`.
- Data: broad `@Query` collections that can grow over time.

## Rules

- Dashboard numbers must come from the same source of truth as detail screens.
- Weekly summaries must respect Monday-first calendar behavior and reverted records.
- Rank blocks should route to rank progression when relevant.
- Avoid repeated heavy sorting/filtering in SwiftUI body for growing data.

## Parallel Use

- Explorers may map data dependencies and repeated computations.
- Workers touching summary formulas share domain/test scope.
- Visual dashboard polish can be separate from formula changes only with clear ownership.

## Tests

Cover weekly strength/cardio summaries, rank progress, reverted-record exclusion, and source-of-truth consistency.
