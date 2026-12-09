---
name: shadowfit-ui-polish
description: Use for SwiftUI layout, visual design, accessibility, Dynamic Type, sheets, keyboards, swipe menus, history rows, training cards, or dashboard/profile UX in Solo Leveling.
---

# ShadowFit UI Polish

Use for visual and interaction changes.

## Visual Language

- Keep the dark Shadow Fit style: dark backgrounds, elevated surfaces, cyan/blue/purple glow accents, warning orange, compact system-window panels, HUD labels, and `AppTheme.Radius` corners (8 chip, 10 tile, 14 panel, 18 hero).
- Reuse `AppTheme`, `hunterPanel`, `shadowFitBackground`, `hunterRootScreen`/`hunterDetailScreen`, `PrimaryActionButton`, `PillView`, `StatTile`, result cards, toasts, and `HunterPressStyle` from `DesignSystem/`.
- Do not introduce a separate design system for one feature.
- Keep screens operational and dense; avoid marketing-page layouts.

## Interaction Rules

- Swipe actions reveal only after the correct gesture direction, remain aligned to row height, and allow at most one active menu.
- Destructive or rollback actions need confirmation.
- Sheets with text inputs need keyboard dismissal and should not trap result screens behind the keyboard.
- Use concise labels; avoid explanatory in-app text unless the user needs it to act.
- Add `accessibilityLabel` or `accessibilityIdentifier` when UI tests or VoiceOver need stable hooks.
- Check text truncation on compact iPhone and iPad widths; use `lineLimit` and `minimumScaleFactor` deliberately.

## Verification

- Build or run focused tests after UI code changes.
- For gesture/sheet work, use simulator/manual or UI tests when feasible.
- Inspect active target membership before extracting shared UI components.
- Use `shadowfit-design-style-reviewer` for independent post-change visual/style audits.

## Parallel Use

- Screens live in `Features/<Area>/`; each area folder and `DesignSystem/**` is single-writer.
- Explorers may audit layout, accessibility, keyboard, and gesture risks read-only.
- UI workers must coordinate accessibility identifiers with UI-test owners.
