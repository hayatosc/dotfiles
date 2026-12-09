---
name: refactoring-code
description: Behavior-preserving code refactoring and measured optimization loops. Use when asked to simplify or deduplicate code.
---

# Refactoring Code

Establish a passing baseline (adding a narrow characterization test first if coverage around the target boundary is weak) and preserve public API compatibility unless breaking changes are requested.

- When a request mixes refactoring with a behavior change, separate the behavior-preserving refactor slice from the behavior change.
- Unify genuine domain duplication, not incidental syntactic similarity; prefer stdlib/platform primitives over single-use abstractions.
- For measurable optimizations (latency, memory, bundle size), run a hypothesis loop: freeze the benchmark baseline, test one hypothesis at a time, keep only measured wins above noise, and immediately revert misses (log multi-step runs in `decision.tsv`).
