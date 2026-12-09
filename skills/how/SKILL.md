---
name: how
description: Explains subsystem architecture, data shapes, runtime flow, and code ownership with path:line citations. Use for "how does X work", code walkthroughs, or placement questions ("where should this live", "which module owns this").
---

# How

Build a working architectural mental model of a subsystem (companion to `why`, which traces historical intent). Explain state ownership, data flow, and boundaries like onboarding a teammate—do not narrate syntax line-by-line.

## Workflow

1. **Scope & Anchor**: For a narrow module, trace direct callers/callees; for a subsystem, locate entry points, authoritative state, core transforms, and persistence/output boundaries.
2. **Map Four Dimensions** (cite exact `path:line` for every claim):
   - **Overview**: Responsibility and boundaries (what it owns and what it delegates).
   - **Data Shapes**: Core types/schemas and where authoritative state lives.
   - **Runtime Flow**: Trigger → transforms → side effects/persistence, calling out sync/async, IPC, or trust boundaries.
   - **Ownership & Gotchas**: Which module owns each invariant (directly answering "where should new logic live") plus ordering, concurrency, caching, or validation traps to preserve when editing.
