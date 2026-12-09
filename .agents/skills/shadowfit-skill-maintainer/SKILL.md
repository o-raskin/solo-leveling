---
name: shadowfit-skill-maintainer
description: Use when creating, updating, validating, or pruning Solo Leveling Codex skills.
---

# ShadowFit Skill Maintainer

Use for changes under `.agents/skills`.

## Rules

- Keep `SKILL.md` concise and procedural.
- Put only `name` and `description` in required frontmatter unless there is a clear need.
- Make descriptions trigger-specific: include the subsystem and when to use it.
- Use references for longer invariants and scripts for repeated deterministic checks.
- Do not add README, changelog, or extra docs inside a skill.
- Avoid duplicating `AGENTS.md`; skills should hold workflow depth, while `AGENTS.md` holds always-on repo guidance.
- Keep all reference files one level from `SKILL.md`.

## Validation

- Verify every skill has:
  - `SKILL.md`
  - valid YAML frontmatter
  - `agents/openai.yaml`
  - no unrelated bundled files
- Prefer `scripts/validate_skills.sh` for deterministic validation.
- Run `git diff --check`.
- Run any scripts added by the skill if they do not mutate tracked files.

## Update Pattern

- Add a rule only after it prevents a real repeated mistake or captures stable project behavior.
- Prefer deleting stale skill guidance over keeping contradictory rules.
- If app architecture changes, update skill routing and `AGENTS.md` together.

## Parallel Use

- `.agents/skills/**` is a single-writer scope.
- Explorers may audit skill gaps and metadata read-only.
- Workers editing skills must update matching `agents/openai.yaml` and run skill validation.
