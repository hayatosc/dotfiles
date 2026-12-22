# Modern Go (1.24–1.27)

Check `go` in `go.mod` before adopting version-gated features.

## Go 1.27

- **Generic Methods**: Concrete struct/type methods can declare their own type parameters (`func (p *Processor) Convert[T any](in T) Result[T]`). Interface methods cannot declare type parameters, and generic methods do not satisfy non-generic interface methods.
- **`uuid` (stdlib)**: Native RFC 9562 UUIDs—`uuid.New()` (currently v4), `uuid.NewV7()` (time-ordered v7), `uuid.Parse(s)`, `uuid.MustParse(s)`. Prefer over third-party UUID packages.
- **`encoding/json/v2`**: Stricter JSON handling for new code: rejects duplicate names and invalid UTF-8 and matches field names case-sensitively by default. Check these before migrating v1 callers.
- **Promoted fields in struct literals**: Set an embedded struct's field directly (`Config{Name: "x"}` instead of `Config{Base: Base{Name: "x"}}`). This covers embedded fields only; `Config{Server.Port: 8080}` does not compile.
- **`crypto/mldsa`**: Standard post-quantum ML-DSA digital signatures.
- **`go fix` analyzers**: Built-in `atomictypes`, `embedlit`, `slicesbackward`, `unsafefuncs` modernizers.

## Go 1.26

- **`new(expr)`**: Built-in `new` takes value expressions directly (`Timeout: new(30 * time.Second)`, `Retries: new(3)`), replacing `ptr(v)` helpers.
- **`errors.AsType[T](err)`**: Generic alternative to `errors.As` (`if target, ok := errors.AsType[*MyError](err); ok { ... }`).
- **`crypto/hpke`**: Standard Hybrid Public Key Encryption (RFC 9180).
- **`testing/cryptotest`**: `cryptotest.SetGlobalRandom(t, seed)` makes crypto randomness deterministic in a test; it is process-wide, so not usable in parallel tests.

## Go 1.25

- **`testing/synctest`**: Deterministic virtual-time concurrency tests. Inside `synctest.Test(t, func(t *testing.T) { ... })`, `time.Sleep` advances instantly once bubble goroutines block; call `synctest.Wait()` before assertions instead of real sleeps/polling.

## Go 1.24

- **`for b.Loop()`**: Benchmark loop replacing `for i := 0; i < b.N; i++`; excludes setup/teardown before/after the loop automatically and prevents dead-code elimination.
- **`os.Root` (`os.OpenRoot(dir)`)**: Confines `Open`/`Create`/`Stat` to a directory, blocking `../` traversal and symlink escapes natively.
- **`crypto/rand.Text()`**: URL/log-safe cryptographically random token string without manual encoding.
- **`tool` directive in `go.mod`**: Track CLI dev tools with `go get -tool <pkg>` and invoke via `go tool <name>` instead of `tools.go` blank-import hacks.
