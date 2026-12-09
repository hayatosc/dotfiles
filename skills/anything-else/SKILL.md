---
name: anything-else
description: Session wrap-up check for related issue updates, untracked follow-ups, uncommitted changes, and cleanup before stopping. Use when the user asks "anything else?", "what is left?", or before wrapping up a session.
---

# Anything Else

Review conversation history, local git/PR state, and related open issues (`gh` when available) for what was touched in this session. Omit speculative or unrelated ideas.

- **Issue upkeep**: issues resolved, partially advanced, duplicated, or made stale by this session's work.
- **New issues**: concrete follow-ups surfaced mid-session that are not yet tracked.
- **Do now**: uncommitted/unpushed work, unrun checks, drifted config/deployments (`chezmoi apply`), lingering background processes, or scratch files.

Reversible local cleanup within session scope may proceed directly. For shared-state mutations (filing/editing/closing issues or PRs, committing, pushing), propose ready-to-run commands or English titles/bodies unless the user already asked to execute them. Lead with `"nothing remaining"` or a concise prioritized list citing session evidence.
