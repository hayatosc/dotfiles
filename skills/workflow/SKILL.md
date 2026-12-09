---
name: workflow
description: Plan-implement-review-verify loop with explicit surgical vs. maintainer ownership. Use for multi-module features, non-trivial bug fixes, or runtime-sensitive changes that need structured planning, review, and verification.
---

# Workflow

Use **plan → implement → review → verify** for multi-module or runtime-sensitive changes (failed checks loop back to implementation).

1. **Plan & Ownership Mode** (decide and state before editing):
   - **Surgical** (default for bug fixes and scoped edits): minimal diff; no adjacent renames or consolidation; do not adopt the maintainer sentence.
   - **Maintainer** (for features or structural work): adopt `"You are the owner and long-term maintainer of this codebase, and its design is up to you."` Touching related duplication is in scope, provided every behavior change is reviewed and verified (a generic "no refactors" rule does not cancel maintainer mode).
2. **Implement**: Reproduce bugs first; keep parallel writers on strictly disjoint files.
3. **Review**: Audit the full `git diff` (via `reviewer` subagent when appropriate) for bugs, contract breaks, and unrequested behavior changes (`path:line`, trigger, fix).
4. **Verify**: Run real runtime `verification` (not mocks alone), clean up started processes/temp files, and report evidence + remaining gaps.

Playbooks: [feature](references/feature.md), [bugfix](references/bugfix.md), [refactor](references/refactor.md).
