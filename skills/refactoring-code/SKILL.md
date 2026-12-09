---
name: refactoring-code
description: Behavior-preserving code refactoring and measured optimization loops. Use when asked to simplify, restructure, or deduplicate code.
---

# Refactoring Code

Establish a passing baseline before editing (adding a narrow characterization test if coverage around the target boundary is weak) and preserve public API compatibility unless breaking changes are requested.

- **Separate Refactor from Behavior Change**: When a request mixes restructuring with a feature or bug fix, land or stage the behavior-preserving refactor slice separately from the behavior change.
- **Deduplicate Real Domain Rules Only**: Unify genuine duplication (same rule and evolution path), not incidental syntactic similarity; prefer stdlib/platform primitives over single-use abstractions.
- **Measured Optimization Loop**: For performance/size goals (latency, memory, bundle size), freeze a benchmark baseline, test one hypothesis at a time, keep only wins clearly above noise, and immediately revert misses (log multi-step runs in `decision.tsv`).

## References (Load Only When Needed)

- Concrete structural moves, duplication cleanup workflow, and smell-to-action map: [refactor-playbook.md](references/refactor-playbook.md)
- Working safely in legacy or weakly tested code (seams, characterization tests, scope control): [legacy-safety-net.md](references/legacy-safety-net.md)
