---
name: verification
description: Verifies runtime behavior by driving the real app (CLI, server, UI, worker) or creating a reusable verify-<app> skill. Use whenever unit tests alone do not prove end-to-end behavior or after runtime-sensitive changes.
---

# Verification

Exercise the real runtime boundary (CLI binary, ephemeral HTTP server, browser UI, or worker)—unit mocks do not count. Skip for type-only edits or changes already covered by an end-to-end suite. If an edit alters existing behavior, verify the prior contract too or report the change explicitly.

When creating a reusable project verifier (`verify-<app>/SKILL.md` under `.agents/skills/` or `.claude/skills/`):

1. Commit a deterministic, non-interactive driver script (`doctor`, `start`, `exercise`, `capture`, `stop`) that prints expected vs. actual on failure, exits non-zero, tears down started processes in a `trap`, and writes logs/screenshots to an ignored `tmp/verify-<app>/` path without secrets.
2. Prove the driver passes on known-good state and fails non-zero on a small intentional break.

Report exact command run, expected vs. actual result, artifact paths, and any unverified gaps. Templates: [skill-template.md](references/skill-template.md), [driver-patterns.md](references/driver-patterns.md).
