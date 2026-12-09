---
name: rust-best-practices
description: Rust design, safety, async, SemVer, and Google Rust Style conventions. Use when writing or reviewing Rust.
---

# Rust Best Practices

Respect `edition` and `rust-version` (MSRV) in `Cargo.toml` (including Rust 2024 `unsafe extern` and explicit `unsafe` inside `unsafe fn`).

## Google Rust Style Defaults ([google-style-guide.md](references/google-style-guide.md))

- Favor unique ownership/borrowing over `Rc`/`Arc` and deep copies; keep application code direct rather than over-generalized.
- No glob imports (`use foo::*;`); keep one module per `use`, qualify free function calls (`module::func()`), and import types unqualified.
- Prefer named struct fields, `enum` over `bool` parameters, `#[non_exhaustive]` on public enums/field-exposed structs, `#[must_use]` on critical return values, `expect("invariant")` over `unwrap()`, and clear `for` loops over convoluted combinators.

## Design Red Flags (Revisit Ownership / State Machine Instead of Masking)

- Appeasement `.clone()`, `Arc`, `'static`, `Box::leak`, or `Box::pin`; lock guards or handles held across `.await`/callbacks; detached tasks with unobserved errors/shutdown; `unsafe` relying on undocumented caller behavior behind a safe API; non-additive Cargo features; unprofiled optimization complexity.

## References (Load Only What Applies)

- Borrow-checker friction & expert traps: [stumbling-blocks.md](references/stumbling-blocks.md) | Contested heuristics: [community-practice.md](references/community-practice.md)
- Ownership, lifetimes, `Pin`, coherence: [core-idioms.md](references/core-idioms.md) | Public API, traits, `dyn`, SemVer: [api-design.md](references/api-design.md)
- Rustdoc (`# Safety`/`# Errors`/`# Panics`), intra-doc links, doctests: [documentation.md](references/documentation.md)
- Post-failure state & panic boundaries: [error-handling.md](references/error-handling.md) | Async cancellation, locking, tasks: [concurrency-async.md](references/concurrency-async.md)
- Unsafe proof kernels, `MaybeUninit`, provenance, FFI: [unsafe-security.md](references/unsafe-security.md)
- Property/Loom/Miri/fuzz verification: [testing.md](references/testing.md) | Profiling & layout: [performance.md](references/performance.md)
- Additive Cargo features, MSRV, public deps: [cargo-tooling.md](references/cargo-tooling.md)
