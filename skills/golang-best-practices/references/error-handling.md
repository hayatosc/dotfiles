# Go Error Handling

## Wrapping & API Boundaries

- Use `%w` when callers should inspect the underlying error (`errors.Is`, `errors.AsType[T]`); use `%v` at stability boundaries when the wrapped error is an implementation detail.
- Prefer `errors.AsType[T](err)` (Go 1.26+) over `var target *MyErr; errors.As(err, &target)` when `go.mod` permits.
- Never compare errors with `==` or type assertions (`err.(*MyErr)`) when wrapping may occur; always use `errors.Is` / `errors.AsType[T]` (or `errors.As`).
- Do not both log and return the same error—handle it once at the boundary with context (`fmt.Errorf("load config %s: %w", path, err)`).

## Error Strings & Sentinels

- Error strings are lowercase with no trailing punctuation (they are composed inside wrappers).
- Define package-level sentinels (`var ErrNotFound = errors.New("not found")`) for expected, caller-actionable conditions; avoid exporting sentinels callers shouldn't couple to.
- Use `errors.Join(errs...)` to aggregate independent failures (e.g., cleanup + primary error) while preserving `errors.Is` / `errors.AsType[T]` matching for every member.

## Cancellation Causes & Panics

- Use `context.WithCancelCause` / `context.WithTimeoutCause` and inspect with `context.Cause(ctx)` when callers need to distinguish why cancellation occurred.
- Reserve `panic` for programmer bugs / impossible invariants; recover at top-level boundaries (HTTP handler, worker loop) and convert to an error with stack context. Never let a library function panic on bad runtime input.
