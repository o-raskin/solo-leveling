---
name: shadowfit-design-style-reviewer
description: Use for audit-only review of Solo Leveling SwiftUI design, visual style, layout consistency, accessibility, screenshots, and app-style regressions after UI work or before handoff.
---

# ShadowFit Design/Style Reviewer

Use for independent UI review. This skill reviews and reports; it does not implement fixes unless the user separately asks for execution.

## Review Focus

- Match the dark Shadow Fit style: dark backgrounds, elevated surfaces, cyan/blue/purple accents, warning orange, compact system-window panels, HUD labels, and `AppTheme.Radius` corners (8 chip, 10 tile, 14 panel, 18 hero).
- Check reuse of `AppTheme`, `hunterPanel`, `shadowFitBackground`, screen chrome helpers, `PrimaryActionButton`, `PillView`, `StatTile`, result cards, toasts, and `HunterPressStyle`.
- Flag one-off visual systems, marketing-style layouts, oversized typography in operational screens, nested cards, inconsistent spacing, and inconsistent menu/sheet treatment.
- Verify text fit, truncation, Dynamic Type resilience, compact iPhone layout, iPad layout, and keyboard dismissal for input sheets.
- Review gesture and state behavior for swipe menus, sheets, confirmations, active menu ownership, and result screens.
- Check accessibility labels or identifiers where VoiceOver, UI tests, or critical user flows need stable hooks.

## Output Rules

- Lead with findings, ordered by severity.
- Include screen, flow, or file references when discoverable.
- Separate confirmed issues from subjective polish suggestions.
- If no issues are found, say so clearly and list remaining verification gaps.
- Keep recommendations aligned with existing app components before proposing new UI primitives.

## Verification

- Prefer simulator screenshots or UI tests for visual/gesture regressions when feasible.
- For code review only, state what was inspected and what was not run.
- Pair with `shadowfit-ui-regression-automation` for critical navigation, gestures, sheets, exporters, and keyboard behavior.
- Pair with `shadowfit-quality-gates` before final merge or release handoff.

## Parallel Use

- Design reviewers can run read-only in parallel with implementation workers.
- Do not edit `ContentView.swift` or design-system files from a reviewer worker unless explicitly reassigned to implementation.
- Return findings in a handoff format suitable for a single UI owner to fix.
