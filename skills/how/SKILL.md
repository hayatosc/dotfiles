---
name: how
description: Explains subsystem architecture, data shapes, runtime flow, and code ownership with path:line citations.
---

# How

Explain the architectural mental model of a subsystem (companion to `why`, which traces historical intent). Anchor claims to `path:line` rather than narrating syntax line-by-line:

- **Overview**: Subsystem responsibility and boundaries.
- **Data Shapes**: Core types/schemas and where authoritative state lives (`path:line`).
- **Runtime Flow**: Trigger → transforms → side effects/persistence, noting sync/async or IPC boundaries.
- **Ownership & Placement**: Which module owns each invariant (directly answer "where should new logic live").
- **Gotchas**: Ordering, concurrency, caching, or validation traps to preserve when editing.
