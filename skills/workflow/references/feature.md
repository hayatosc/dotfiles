# Feature

Default to maintainer mode when the feature needs new structure; state it before editing.

1. Plan: outcome, users, scope, acceptance evidence, affected modules. Use `architect` when introducing new module boundaries or shared state, and `statechart` for non-trivial state machines.
2. Implement in small units; keep unrelated changes out.
3. Review: defects, contracts, error paths, tests.
4. Verify: drive the feature end to end and capture evidence.
5. Ship only when checks and verification pass.

Ask only for an unauthorized destructive or external action, or for information only the user has. Decide everything else with the recommended option and report it.
