# Export/Import Contract

Use this reference for progress backup, restore, and persistence changes.

## Export

- `ProgressExportService.Payload.exportVersion` is the public compatibility gate.
- Keep payload JSON deterministic where possible: pretty printed, sorted keys, ISO-8601 dates.
- Include only data that can be safely restored without duplicating local history.
- When adding fields, prefer optional decoding for backward compatibility.

## Import

- Supported versions must be explicit.
- Unsupported versions should throw `ProgressPersistenceError.unsupportedVersion`.
- Imported profile values must be clamped to valid ranges.
- Exercise progress matching must use `ProgressionService.exerciseProgressKey(for:)`.
- Cardio progress matching should use normalized cardio type.
- Import should call `modelContext.save()` and log `progressImported`.
- Security-scoped resource access must wrap file reads from `.fileImporter`.

## Reset

- Reset should clear completions, set logs, cardio sessions/progress, quest completions, penalties, rewards, food entries, exercise progress, and activity logs as documented by UI copy.
- Reset should reinitialize profile counters and training index.
- Reset should insert a reset activity log after deletions.

## Tests To Add When Touched

- Current export encodes and decodes.
- Old export version decodes when new optional fields are absent.
- Unsupported export version fails.
- Alias exercise import merges into the existing canonical record.
- Reset leaves no stale progression records.
