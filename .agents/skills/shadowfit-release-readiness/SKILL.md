---
name: shadowfit-release-readiness
description: Use for App Store, TestFlight, archive, versioning, release notes, privacy review, entitlements, capabilities, or shipping readiness.
---

# ShadowFit Release Readiness

Use when preparing a build for external users.

## Checks

- Archive/build configuration and signing assumptions.
- Bundle/version/build metadata.
- SwiftData schema and migration risk.
- Export/import compatibility and privacy claims.
- Notification permission behavior and local-only reminder scope.
- Whether `RestTimerLiveActivityExtension/` has a real target before claiming Live Activity support.

## Rules

- Do not overclaim inactive targets or unimplemented integrations.
- Release notes should match actual user-visible changes.
- Privacy notes must reflect stored/exported data and any external services.

## Parallel Use

- Explorers may audit release metadata, privacy, and capabilities.
- Workers should not change signing/capabilities and app behavior in the same unsupervised scope.
- Coordinate with CI ops, persistence, privacy, and showcase skills.
