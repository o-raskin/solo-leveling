---
name: shadowfit-quality-gates
description: Use for broad PR review, production-quality cleanup, formatting/lint/static-analysis requests, target membership audits, or pre-merge validation.
---

# ShadowFit Quality Gates

Use before merging broad or risky work.

## Checks

- `git diff --check`
- Active target membership vs stale excluded folders.
- Force unwrap, `try!`, broad `try?`, TODO/FIXME, and debug print audits when relevant.
- `xcodebuild -list -project solo-leveling.xcodeproj`
- `scripts/run_regression_baseline.sh` for logic changes.
- `scripts/validate_skills.sh` for skill changes.

## Rules

- Do not introduce SwiftLint, SwiftFormat, package managers, or new dependencies without approval.
- Treat generated/cache output as non-source unless tracked intentionally.
- Report environment failures separately from code failures.

## Parallel Use

- Explorers can run read-only audits in parallel with implementation.
- One verifier should own final quality-gate results.
- Do not let multiple workers run formatters or rewrite shared files.
