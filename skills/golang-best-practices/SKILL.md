---
name: golang-best-practices
description: Go 1.24-1.27 idioms and design defaults. Use when implementing or reviewing Go packages.
---

# Go Best Practices

Respect the `go` version in `go.mod` (defaulting to Go 1.27 for new code).

- Prefer synchronous APIs with caller-owned concurrency; make goroutine lifetime, cancellation, and shutdown explicit (no fire-and-forget goroutines).
- Where `go.mod` permits, prefer Go 1.24–1.27 stdlib features over legacy patterns or extra deps: `uuid` and `encoding/json/v2` (1.27+), `new(expr)` and `errors.AsType[T]` (1.26+), `testing/synctest` for virtual-time concurrency tests (1.25+), `for b.Loop()`, `os.Root`, `crypto/rand.Text()`, and `go get -tool` (1.24+).
- Full Go 1.24–1.27 API reference and migration patterns: [modernize.md](references/modernize.md).
- Run `go test` on affected packages (add `-race` when shared state or concurrency is touched).
