---
name: typescript-best-practices
description: TypeScript 7 / tsrs type-safety, narrowing, and tsconfig/oxlint conventions. Use when writing or reviewing TypeScript.
---

# TypeScript Best Practices

- Use local inference internally and explicit types at public module boundaries; narrow external inputs from `unknown` without unsafe `as` casts, `@ts-ignore`, or `@ts-expect-error` workarounds.
- Reuse the repository's existing validation library rather than adding a new dependency for a typing fix, and keep `tsconfig`/linter strictness edits scoped to the request.
- `tsrs` (Rust TypeScript 7.1+ compiler/LSP), `tsconfig` strictness baseline, and `oxlint` + `tsrs` type-aware linting rules: [config-baseline.md](references/config-baseline.md).
