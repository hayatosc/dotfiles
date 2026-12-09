---
name: why
description: Investigates historical intent, trade-offs, and constraints behind code via git blame/log, PRs, issues, and ADRs. Use for "why was this built this way", "why did we choose X", regressions, or legacy constraints.
---

# Why

Uncover the historical forces and trade-offs behind existing code (companion to `how`, which maps current runtime mechanics).

## Workflow

1. **Anchor & Trace History** (query in parallel; note inaccessible sources as coverage gaps):
   ```bash
   git blame -L <start>,<end> <file>
   git log -L <start>,<end>:<file>
   git log -S "<symbol>" --oneline -20
   ```
   When commits reference PRs or issues, inspect discussions via `gh`:
   ```bash
   gh pr view <num> --json title,body,author,createdAt,mergedAt,comments,reviews
   gh issue view <num> --json title,body,comments
   ```
   Also check ADRs/docs and defensive regression tests (guards, retries, timeouts often point to past incidents).

2. **Label Every Claim by Epistemic Tier**:
   - **Documented Fact**: Explicitly stated in a cited commit, PR, issue, or ADR (`[commit abc1234]`, `[PR #123]`).
   - **Strong Inference**: Directly implied by a regression test, diff shape, or defensive guard (`path:line`).
   - **Hypothesis**: Plausible rationale where records are silent—explicitly flagged as unconfirmed.

Report: **Code Anchor** (`path:line`, originating commits/PRs), **Documented Findings**, **Inferred Constraints**, **Open Unknowns**, and (when preparing an edit) **Preserve / Safe to Change / Risks**.
