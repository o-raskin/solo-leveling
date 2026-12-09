---
name: shadowfit-quest-system
description: Use for DailyQuest, daily or weekly cadence, quest grouping, automatic scheduled training quest completion, recovery quests, bodyweight quests, or quest seed tuning.
---

# ShadowFit Quest System

Use for daily/weekly quest behavior.

## Active Areas

- Models: `DailyQuest`, `DailyQuestCompletion`.
- Seed data: `SeedDataService`.
- Domain: quest helpers in `ProgressionService`.
- UI: `DailyQuestsView` and quest result flows.

## Rules

- Preserve daily vs weekly cadence semantics.
- Group hydration, protein, and nutrition under `nutrition`; sleep and recovery under `recovery`.
- Scheduled mandatory training quest should remain automatic and should not be manually completed.
- Quest completions must create consistent XP/token/account activity effects.
- Seed updates must be idempotent and safe for existing user data.

## Parallel Use

- Explorers may map quest categories, cadence, and completion call sites.
- Workers touching quest rewards or scheduled quest logic share the ledger scope.
- Coordinate with nutrition, reminders, reward economy, and persistence skills.

## Tests

Cover grouping, cadence, automatic scheduled quest completion, optional rewards, and seed idempotency.
