---
name: shadowfit-performance
description: Use when a Solo Leveling change may affect launch time, scrolling, large lists, SwiftUI body recomputation, animations, SwiftData fetch cost, or memory.
---

# ShadowFit Performance

Use for performance-sensitive changes and reviews.

## Hot Spots

- `ContentView.swift` contains large SwiftUI screens with many computed filters and sorts.
- Several views query broad collections with `@Query` and filter in memory.
- History, calendar, training detail, cardio progress, and profile screens can grow with user history.
- Some animations repeat forever; avoid adding continuous animation without value.

## Review Checklist

- Avoid expensive sorting/filtering repeatedly inside `body` for growing data.
- Prefer local cached computed values only when they reduce repeated work without stale state.
- Keep SwiftData fetch scope as narrow as practical.
- Ensure list row identity is stable.
- Avoid nested heavy `ForEach` over full history where a date-filtered subset is enough.
- Avoid creating new timers/tasks from repeated `onAppear` without cancellation or idempotence.
- Keep animations bounded and respect interaction performance over decorative effects.

## Verification

- Run unit tests for logic changes.
- For suspected performance regressions, profile with Instruments SwiftUI/Time Profiler manually and report the observation.
- If no profiler run is feasible, inspect algorithmic complexity and data growth paths explicitly in the final response.

## Parallel Use

- Explorers may run read-only hot-spot audits while implementation proceeds.
- Workers should not combine performance refactors with behavior changes unless explicitly assigned.
- Performance reviewers should return algorithmic risks and validation suggestions in handoff format.
