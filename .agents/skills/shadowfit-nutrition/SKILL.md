---
name: shadowfit-nutrition
description: Use for FoodEntry, NutritionGoal, meal logging, macro totals, hydration/protein quests, food photo analysis, nutrition export/import, or nutrition dashboard work.
---

# ShadowFit Nutrition

Use for nutrition tracking and food logging.

## Active Areas

- Models: `FoodEntry`, `NutritionGoal`.
- Domain: `NutritionService`, `FoodPhotoAnalysisService`.
- UI/export: nutrition/profile flows in `ContentView.swift` and export/import payloads.

## Rules

- Daily totals must filter by calendar day, not raw date equality.
- Nutrition quests should stay in the `nutrition` category unless product intent changes.
- Do not ship direct AI API calls or hardcoded API keys in the app.
- Photo analysis must remain behind a backend or safe mock until a backend exists.
- Persisted nutrition fields require export/import compatibility review.

## Parallel Use

- Explorers may audit meal flows, quest links, and export fields.
- Workers may own nutrition domain/data changes or nutrition UI changes, not both unless assigned.
- Coordinate with quest, persistence, privacy, and dashboard skills.

## Tests

Cover daily totals, nutrition quest grouping, export/import decoding, and placeholder analysis behavior.
