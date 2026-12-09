---
name: why
description: Investigates historical intent and constraints behind code via git blame/log, PRs, issues, and ADRs.
---

# Why

Uncover the historical forces and trade-offs behind existing code (companion to `how`, which maps current runtime mechanics). Query git blame/`log -L`/`log -S`, linked PRs/issues (`gh`), ADRs, and defensive regression tests in parallel; record inaccessible sources explicitly as coverage gaps.

Label every claim by epistemic tier:

- **Documented Fact**: Explicitly stated in a cited commit, PR, issue, or ADR (`[commit abc1234]`, `[PR #123]`).
- **Strong Inference**: Directly implied by a regression test, diff shape, or defensive guard (`path:line`).
- **Hypothesis**: Plausible rationale consistent with code where records are silent—flagged as unconfirmed.

Report: **Code Anchor** (`path:line`, originating commits/PRs), **Documented Findings**, **Inferred Constraints**, **Open Unknowns**, and (when preparing an edit) **Preserve / Safe to Change / Risks**.
