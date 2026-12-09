# Legacy Safety Net

Use this reference when tests are weak, behavior is murky, or the target code is brittle.

## Minimum Safety Net Options

Pick the lightest check that still makes regressions visible:

- Existing unit/integration/e2e tests covering the boundary
- A narrow characterization test locking current inputs → outputs
- Golden fixture or serialized output diff
- Deterministic manual repro script with explicit expected output

## Creating Seams

When code is hard to isolate directly:

- Wrap global state, clock/time, randomness, or env lookups behind small adapters.
- Separate framework callbacks/handlers from pure domain logic.
- Pull data fetching and persistence behind narrow interfaces.
- Extract parsing and decision-making out of effectful orchestration.

## Characterization & Scope Rules

- Capture representative inputs and outputs *before* editing; prefer several small examples over one giant fixture.
- Preserve quirky edge-case behavior unless the user explicitly asked to change it—if existing behavior looks buggy, note it explicitly rather than silently altering it.
- Keep edits local to the protected boundary; never broaden a legacy refactor into speculative cleanup outside the safety net.
