---
name: shadowfit-ui-regression-automation
description: Use for UI tests, accessibility identifiers, navigation flows, sheets, gestures, file importer/exporter UI, screenshots, or critical UI regression automation.
---

# ShadowFit UI Regression Automation

Use for automated UI coverage.

## Active Areas

- `solo-levelingUITests/**`
- Accessibility identifiers/labels in active SwiftUI views
- `scripts/run_regression_baseline.sh` with `RUN_UI_TESTS=1`

## Rules

- Prefer stable accessibility identifiers for critical controls.
- UI tests should cover user-visible flows that unit tests cannot cover.
- Keep UI tests resilient to seeded data and simulator timing.
- File exporter/importer, history navigation, sheets, and swipe gestures need explicit UI or manual verification.

## Parallel Use

- Explorers may map UI flows and missing identifiers.
- One worker should own UI test file edits.
- App UI changes and UI test changes can be parallel only with clear identifier contracts.

## Validation

Run `RUN_UI_TESTS=1 scripts/run_regression_baseline.sh` when UI automation behavior changes.
