---
name: blast-radius
description: Finds non-obvious downstream breakage of a diff and proves the core safety assumption by executing real code. Use for "blast radius of X" or evaluating risky diffs.
---

# Blast Radius

Uncover breakage that direct grep/symbol search misses: wire/API/DB schemas, async/lifecycle ordering, feature-flag or config combinations, caching/invalidation, and indirect consumers.

## Confidence Ladder (Do Not Trust Plausible Prose)

For each safety-critical fact, push to the highest feasible level:

1. **Asserted**: Stated without proof (unreliable).
2. **Cited**: Pointed to exact code (`path:line`) or upstream definitions.
3. **Reasoned**: Traced control/data flow step by step.
4. **Executed**: Proven via a real test, CLI run, or temporary scratch script calling the actual code (fails loudly if wrong; delete scratch files after capturing output).
5. **Observed**: Demonstrated in the live running app.

Any safety claim below Level 4 must be explicitly marked **unproven**.

## Workflow

1. **Examine the Diff**: Identify behavioral shifts, contract changes, and implicit assumptions.
2. **Isolate the Keystone Safety Fact**: Pinpoint the one central assumption safety depends on (e.g., "this helper only mutates expired entries") and prove it at Level 4+.
3. **Probe Non-Obvious Surfaces**: Check serialization/wire formats, migrations, startup/shutdown ordering, error paths, and cross-module invariants.

Report: **Behavioral Shift**, **Keystone Safety Fact** (with literal command/output evidence), **Active Risks** (`path:line`, trigger, impact), and **Cleared Cases**.
