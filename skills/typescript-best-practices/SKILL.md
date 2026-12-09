---
name: typescript-best-practices
description: TypeScript 7 / tsrs type-safety, narrowing, domain modeling, and tsconfig/oxlint conventions. Use when writing or reviewing TypeScript.
---

# TypeScript Best Practices

- **Boundaries & Inference**: Use local inference internally and explicit types at public module boundaries; treat external inputs (JSON, HTTP, env, storage, DOM) as `unknown` and narrow via type guards or the repository's existing validation library.
- **No Unsound Escape Hatches**: Avoid `any`, unsafe `as` casts, `@ts-ignore`, and `@ts-expect-error` to silence compiler errors. If unsafety is unavoidable at a third-party boundary, isolate it in one small helper with a comment explaining the invariant.
- **Scoped Config Edits**: Reuse existing validation/linting tooling; do not add dependencies or broaden `tsconfig`/linter strictness outside the requested scope.

## References (Load Only When Needed)

- Narrowing, replacing `any`/`as`, discriminated unions, `satisfies`, branded types, `noUncheckedIndexedAccess` / `exactOptionalPropertyTypes` traps: [type-safety-patterns.md](references/type-safety-patterns.md)
- `tsrs` (Rust TypeScript 7.1+ compiler/LSP), `tsconfig` strictness baseline, and `oxlint` + `tsrs` type-aware linting rules: [config-baseline.md](references/config-baseline.md)
