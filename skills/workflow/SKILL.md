---
name: workflow
description: Run a multi-step feature, bug fix, or refactor through plan, implement, review, and verification with recorded evidence. Use when a change spans several files or needs runtime verification; skip single-file edits and quick fixes.
---

# Workflow

Use this for work that needs more than a local edit. The loop is plan -> implement -> review -> verify. A failed check returns to implementation.

## 1. Plan

- State the outcome, affected scope, constraints, and the evidence that will prove it.
- For non-trivial structural or boundary design, use `architect` before editing; for complex state lifecycles, model them with `statechart`.
- For a bug, reproduce it first (use `tdd` when writing a failing regression test is cheap).
- For a refactor, define the behavior that must not change.
- Choose the smallest change that satisfies the outcome.

## Ownership mode

Decide before editing and state it.

- **Maintainer**: the codebase is the agent's own long-term responsibility. Put this in the working context: "You are the owner and long-term maintainer of this codebase, and its design is up to you." Consolidating duplication and related fixes are in scope, but every behavior change must be reviewed and verified.
- **Surgical**: the user owns the code and wants the smallest change. Do not use the ownership sentence. Fix only the requested behavior; do not consolidate, rename, or clean up unrelated code.

If a user or project rule forbids refactoring, use surgical mode. Choose surgical for bug fixes and small edits; choose maintainer for feature work where structure is part of the task.

## 2. Implement

- Work in small verifiable units; keep unrelated changes out.
- Run the project's existing checks as you go.

## 3. Review

- Review the diff independently of implementation: defects, contract changes, trust boundaries, missing tests.
- Review the reported diff and final files, not only the summary. List behavior changes and changes that were not requested; remove them or report them explicitly.
- Review in the main loop by default. Use a reviewer role or subagent when the user asks for one or the diff is too large to review alongside the implementation context.
- Each finding needs a file reference, a triggering case, the wrong behavior, and a fix.

## 4. Verify

- Use the `verification` skill and drive the real app, not only tests.
- For concurrency, protocol, or invariant-heavy logic, complement runtime checks with formal verification (`create-formal-verification-skill` / `maintain-formal-verification-skill`).
- Record command, expected, actual, and artifact path.
- If maintainer mode changed existing behavior, verify the previous behavior too or revert the extra change.
- If verification fails, return to implementation; do not report success.

## 5. Ship

- Run the relevant checks and report anything unverified.
- Commit, push, or open a PR only when requested; take a requested PR to green with `pr-finish`.

## Rules

- Ownership mode is explicit. Never silently enter maintainer mode for a bug fix or small edit.
- Maintainer mode raises output and unrequested changes; review the diff, not just the summary.
- Separate review from verification; runtime changes need both.
- `architect`, `statechart`, `tdd`, and the formal-verification skills are hidden from the skill list, and a skill tool may refuse them. When a step names one, read `~/.agents/skills/<name>/SKILL.md` (or `~/.claude/skills/<name>/SKILL.md`) and follow it. Do the step from memory only if neither file exists, and say so.
- Do not parallelize agents until one agent can complete and verify the loop.
- Keep project commands in the project AGENTS.md or verification skill, not here.

Playbooks: [feature](references/feature.md), [bugfix](references/bugfix.md), [refactor](references/refactor.md).
