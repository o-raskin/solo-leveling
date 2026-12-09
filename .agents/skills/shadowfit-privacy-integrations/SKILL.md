---
name: shadowfit-privacy-integrations
description: Use for AI/backend boundaries, photo analysis privacy, Garmin or HealthKit-style integrations, permissions, sensitive data, or no-in-app-api-key checks.
---

# ShadowFit Privacy Integrations

Use for external data, AI, and permissions.

## Rules

- Do not hardcode API keys, tokens, or direct OpenAI calls in the iOS app.
- Food photo analysis must go through a backend or stay mocked.
- New permissioned integrations need user-facing purpose, opt-in behavior, and failure states.
- Imported health/cardio data should preserve activity identity and avoid duplicate progress records.
- Export/import and privacy copy must stay aligned with actual stored data.

## Parallel Use

- Explorers may audit data flows, permissions, and privacy claims.
- Workers touching integration persistence must coordinate with SwiftData and export/import owners.
- Security/privacy review can run in parallel as read-only verification.

## Tests

Cover decoding/import boundaries, duplicate prevention, permission fallback behavior where practical, and absence of hardcoded secrets.
