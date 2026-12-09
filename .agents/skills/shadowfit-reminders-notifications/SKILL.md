---
name: shadowfit-reminders-notifications
description: Use for daily reminders, rest timer notifications, notification permissions, AppStorage reminder state, scheduling, cancellation, or local notification tests.
---

# ShadowFit Reminders Notifications

Use for local notification and reminder behavior.

## Active Areas

- App core: `NotificationServices.swift`, `NotificationPresentationDelegate.swift`.
- App state: daily reminder `AppStorage` settings in root/profile flows.
- UI: reminder settings and rest timer flows in `ContentView.swift`.

## Rules

- Local notifications only; do not introduce APNS.
- Clamp reminder hour/minute inputs.
- Respect denied permission and surface a useful user state.
- Rest timer completion notifications must be scheduled, replaced, and canceled predictably.
- Result screens with keyboards must dismiss focus before presenting reports.

## Parallel Use

- Explorers may inspect permission, scheduling, and UI state flows.
- Workers touching notification services should not also own unrelated profile UI unless assigned.
- Coordinate with UI polish, persistence, and test architect skills.

## Tests

Cover date components, permission-state mapping where practical, scheduling identifiers, and cancellation behavior.
