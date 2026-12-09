---
name: shadowfit-ci-ops
description: Use for GitHub Actions, scripts, Xcode runner setup, simulator destinations, CI failures, UI-test opt-in, or regression command changes.
---

# ShadowFit CI Ops

Use for CI and local regression scripts.

## Active Areas

- `.github/workflows/**`
- `scripts/run_regression_baseline.sh`
- Skill validation scripts

## Rules

- CI should run commands that work locally.
- Keep simulator destination discovery robust; allow explicit `DESTINATION`.
- Unit tests are default; UI tests are opt-in with `RUN_UI_TESTS=1` unless intentionally enabled.
- Treat CoreSimulator service failures separately from compile/test failures.
- Do not add external tooling without approval.

## Parallel Use

- Explorers may inspect workflows and command logs.
- Workers touching CI/scripts should own those files and not edit app code.
- Coordinate with quality gates and test architect skills.

## Validation

Run shell syntax checks, skill validation when relevant, and the regression command when CI behavior changes.
