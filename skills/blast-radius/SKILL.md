---
name: blast-radius
description: Finds non-obvious downstream breakage of a diff and proves the core safety assumption by executing real code.
---

# Blast Radius

Look past direct symbol callers: check wire/DB schemas, async/lifecycle ordering, feature-flag combinations, and indirect consumers.

1. Pinpoint the **keystone safety fact** the diff relies on (e.g., "only mutates expired entries").
2. Prove it by **executing real code** (targeted test, CLI run, or temporary scratch script—delete scratch files after capturing output). Mark any claim below executed/observed level explicitly as **unproven**.

Report: **Behavioral Shift**, **Keystone Safety Fact** (with literal execution evidence), **Active Risks** (`path:line`, trigger, impact), and **Cleared Cases**.
