---
name: shadowfit-agent-handoff-verifier
description: Use after Solo Leveling subagents or workers return changes, findings, or handoffs that need integration review.
---

# ShadowFit Agent Handoff Verifier

Use after any delegated subagent work.

## Checks

- Confirm the returned work stayed within the assigned write scope.
- Verify touched files are active target files unless target membership was assigned.
- Compare claimed behavior changes against the diff.
- Check coupled risks: ledger replay, SwiftData schema, export/import, history rollback, and tests.
- Reject edits in stale excluded folders unless target membership was explicitly part of the task.
- Consolidate test ownership; avoid duplicate or conflicting edits to `solo_levelingTests.swift`.

## Handoff Review Output

Return:

- accept, accept with follow-up, or reject;
- files changed by the worker;
- scope violations, if any;
- required integration edits;
- required validation commands.

## Parallel Use

This skill is verifier-only. Do not use it to implement changes.
