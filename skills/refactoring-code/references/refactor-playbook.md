# Refactor Playbook

Follow the repository's existing naming, comment, and style conventions.

## Structural Moves

- **Rename**: Align names with current role and units/bounds. Do not bundle broad renames with structural edits.
- **Extract**: Move sub-problems, pure utility logic, or distinct phases into named helpers.
- **Split**: Separate phases (parse → validate → execute → format) or decouple unrelated responsibilities.
- **Decompose Flow**: Replace boolean state/loop flags and deep nesting with early returns/breaks and explanatory variables.
- **Move**: Move logic toward the module that owns the data. Complete renames and extractions first.
- **Isolate Side Effects**: Push I/O and state mutations to the edges; keep decision logic pure.
- **De-engineer**: Remove single-implementation interfaces, pass-through wrappers, and unused flags. Replace custom helpers with stdlib/native primitives when they fit. Judge simplification by clarity and behavior, not raw line count.

## Duplication Cleanup Workflow

1. **Detect**: Search via `rg` or `ast-grep`.
2. **Classify**: Genuine duplication (same domain rule/change reason) vs. accidental similarity (different semantics—leave separate).
3. **Migrate**: Extract shared helper → migrate call sites one by one → verify after each step → delete old code.

## Smell → Action

- Giant / multi-task function → split by phase or extract pure helpers.
- Tangled conditionals / boolean flags → explanatory variables, De Morgan's, early returns.
- Entangled I/O + business logic → isolate side effects behind a narrow boundary.
- Single-impl interface or pass-through wrapper → inline and call directly.
