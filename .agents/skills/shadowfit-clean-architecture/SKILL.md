---
name: shadowfit-clean-architecture
description: Use for modularization, extracting services/views/models, reducing ContentView.swift or Item.swift, changing target membership, or preparing Solo Leveling architecture for interview-quality presentation.
---

# ShadowFit Clean Architecture

Use when changing structure rather than one local behavior.

## Current Reality

- Production UI behavior is still concentrated in `ContentView.swift`, while active model, domain, data, design-system, and app-core logic has started moving into `Item.swift`, `Domain/`, `Data/`, `DesignSystem/`, and `AppCore/`.
- Split folders exist but are excluded from the app target.
- The project uses Xcode filesystem-synchronized groups with explicit membership exceptions.

## Extraction Strategy

1. Add tests around behavior before moving logic.
2. Extract pure domain logic first, then UI components.
3. Move one subsystem at a time: progression, cardio, strength, persistence, history, or design.
4. Verify target membership in `project.pbxproj` after any move.
5. Avoid changing behavior and file organization in the same patch unless tests pin the behavior.

## Boundaries To Prefer

- Domain services: progression, cardio scoring, strength scoring, ledger replay, export/import.
- View modules: dashboard, training, cardio, quests, history, profile, reusable result cards.
- Models: SwiftData model declarations in `Item.swift`, payload DTOs in active domain files, keeping schema registration explicit in `ShadowFitModelContainerFactory`.

## Done Criteria

- Active target compiles.
- Existing tests pass.
- No duplicate stale implementation remains active.
- `AGENTS.md` and skills still route future agents to the correct files.

## Parallel Use

- Explorers may map target membership and extraction boundaries.
- Workers may extract only one subsystem at a time with an explicit write scope.
- Do not split `ContentView.swift` among multiple UI workers until the relevant views are extracted into active files.
