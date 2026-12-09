# Go Testing, Style & Security Defaults

## Testing

- Use table-driven tests with `t.Run(tc.name, ...)` for multi-case logic; include clear failure messages (`got ..., want ...`).
- Mark test helpers with `t.Helper()`; use `t.Cleanup(...)`, `t.TempDir()`, `t.Setenv(...)`, and `t.Chdir(...)` (Go 1.24+) instead of manual teardown.
- On Go 1.24+, write benchmarks with `for b.Loop() { ... }` instead of `for i := 0; i < b.N; i++`.
- Prefer real in-memory/local implementations or `httptest.NewServer` over mock frameworks; introduce small consumer-side interfaces only at real seams.

## Style & Receiver Discipline

- Be consistent with receiver types on a struct: if any method mutates state, holds a `sync.Mutex`, or is large, use pointer receivers across all methods on that type.
- Define interfaces where they are *used*, not where they are implemented, and keep them small (1–3 methods).
- Avoid naked returns in functions longer than a few lines; use named result parameters only when they clarify documentation or are required for `defer` error modification.
- Preallocate slices/maps (`make([]T, 0, n)`) on hot paths when the size is known.

## Security Traps

- Use `os.Root` (`os.OpenRoot`, Go 1.24+) to confine filesystem operations against path traversal instead of hand-rolled `filepath.Clean` + prefix checks.
- Use `crypto/rand` (`crypto/rand.Text()` on Go 1.24+) for tokens/IDs/nonces—never `math/rand/v2` for security-sensitive values.
- Always use parameterized SQL queries; never format user input into SQL or shell commands.
