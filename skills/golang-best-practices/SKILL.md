---
name: golang-best-practices
description: Go 1.24-1.27 idioms, error handling, concurrency, testing, and stdlib modernization. Use when implementing or reviewing Go packages.
---

# Go Best Practices

Respect the `go` version in `go.mod` (defaulting to Go 1.27 for new code).

- **API & Design**: Accept narrow interfaces at the consumer, return concrete types; keep APIs synchronous and let callers own concurrency.
- **Error Handling**: Wrap with `%w` only when callers are expected to match via `errors.Is` / `errors.AsType[T]` (otherwise `%v` to avoid coupling to internal errors); never panic across package boundaries.
- **Concurrency**: Every goroutine must have an explicit owner, cancellation path (`context.Context` as first arg, never in structs), and shutdown guarantee—no fire-and-forget goroutines.
- **Modern Stdlib (1.24–1.27)**: Prefer `uuid` and `encoding/json/v2` (1.27+), `new(expr)` and `errors.AsType[T]` (1.26+), `testing/synctest` and `sync.WaitGroup.Go` (1.25+), `for b.Loop()`, `os.Root`, `crypto/rand.Text()`, and `go get -tool` (1.24+).
- **Verification**: Run `go test ./...` on affected packages, adding `-race` whenever shared state or concurrency is touched.

## References (Load Only When Needed)

- Go 1.24–1.27 API reference & migration patterns: [modernize.md](references/modernize.md)
- Error wrapping, sentinels, `errors.AsType[T]`, `errors.Join`, cancel causes: [error-handling.md](references/error-handling.md)
- Goroutine lifetimes, `errgroup`, channels/timers, `testing/synctest`: [concurrency.md](references/concurrency.md)
- Table-driven tests, helpers, benchmarks, receiver style, `os.Root` security: [testing-and-style.md](references/testing-and-style.md)
