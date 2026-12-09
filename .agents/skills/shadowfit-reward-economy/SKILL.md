---
name: shadowfit-reward-economy
description: Use for Reward, RewardRedemption, reward token pricing, reward catalog seed data, redemption UX, penalty debt interactions, or reward activity logs.
---

# ShadowFit Reward Economy

Use for token earning and spending.

## Active Areas

- Models: `Reward`, `RewardRedemption`, `UserProfile.rewardTokens`.
- Domain: reward redemption and training settlement in `ProgressionService`.
- Seed data: reward catalog in `SeedDataService`.
- UI: `RewardsView` and history/activity logs.

## Rules

- Token changes must stay ledger-visible through completion, redemption, penalty settlement, or activity logs.
- Penalty debt can consume training tokens; do not bypass settlement rules.
- Reward seed changes must update existing active rewards idempotently.
- Price changes should be intentional and consistent with the current reward scale.

## Parallel Use

- Explorers may audit token sources/sinks and catalog state.
- Workers touching reward settlement share ledger scope.
- Catalog-only seed edits can be separate from UI if tests are owned by one worker.

## Tests

Cover redemption, token settlement, penalty debt interactions, reward seed sync, and replay consistency.
