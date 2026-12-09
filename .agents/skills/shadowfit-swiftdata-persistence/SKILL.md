---
name: shadowfit-swiftdata-persistence
description: Use for SwiftData models, schema registration, migrations, seed data, export/import, reset, file exporter/importer, or local notification persistence state in Solo Leveling.
---

# ShadowFit SwiftData Persistence

Use whenever data shape, persistence boundaries, or file import/export can change.

## Active Areas

- SwiftData schema: `solo-leveling/AppCore/ShadowFitModelContainer.swift`.
- Models: `solo-leveling/Item.swift`.
- Seed data: `solo-leveling/Data/SeedDataService.swift`.
- Export/import/reset/profile UI: `ProfileView` and `ProgressExportService` in `ContentView.swift`.

## Rules

- Any new `@Model` used by production must be registered in the app schema.
- Treat schema changes as user-data changes; consider optional fields and backward compatibility first.
- Seed logic must be idempotent and safe on existing user data.
- Do not duplicate canonical exercise or cardio progress records during import.
- Preserve security-scoped access for imported file URLs.
- Export payload changes need version review and decoding tests for older payloads.
- Avoid broad `try?` swallowing when the user needs actionable import/export errors.
- Reset must delete all progression records it claims to delete and leave seedable baseline intact.

## Reference

Read `references/export-import-contract.md` when changing export payloads, import behavior, reset, or file exporter/importer UI.

## Tests

Cover encoding, decoding older versions, unsupported versions, canonical merge behavior, and failure messages where practical.

## Parallel Use

- Persistence/schema/export/import/reset work is a coordinated single-writer scope.
- Explorers may audit schema registration, seed idempotency, and export contracts.
- Workers must coordinate with ledger, privacy, and test ownership before changing persisted shape.
