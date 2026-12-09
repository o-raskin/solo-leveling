---
name: shadowfit-github-showcase
description: Use for README, screenshots, CI, project structure, contribution docs, privacy notes, demo data, release polish, or making Solo Leveling interview/GitHub-ready.
---

# ShadowFit GitHub Showcase

Use for public-facing repo quality.

## Priorities

- Show the app as a polished SwiftUI + SwiftData fitness/RPG product, not a code dump.
- Make setup and verification one-command where possible.
- Document architecture honestly, including current active files and planned modularization.
- Include screenshots or simulator captures for dashboard, training, cardio, history, and profile.
- Add privacy notes for local data, notifications, export/import, and no direct AI API keys in-app.
- Add CI only with commands that already work locally.

## Suggested Assets

- README with feature overview, architecture, setup, tests, screenshots, and roadmap.
- GitHub Actions for build/unit tests on macOS runner.
- Issue/PR templates that require regression scenario and test command.
- Demo-data notes or reset/import instructions.

## Quality Bar

- Avoid overclaiming architecture maturity.
- Keep screenshots current with actual app UI.
- Prefer concise technical writing that an interviewer can scan quickly.

## Parallel Use

- Explorers may audit docs, screenshots, CI, and public-facing gaps.
- Workers can own docs/showcase files separately from app code.
- Coordinate CI changes with `shadowfit-ci-ops` and release claims with `shadowfit-release-readiness`.
