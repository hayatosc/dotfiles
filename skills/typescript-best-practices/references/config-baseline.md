# TypeScript 7 / tsrs & Oxlint Configuration Baseline

## Type Checker (`tsrs` / `tsc`) & `tsconfig.json`

- Prefer `tsrs` (`oxc-project/tsrs`, drop-in Rust port of TypeScript 7.1; its major.minor follows the TypeScript release it ports) for new or Oxc-stack setups: run `tsrs --noEmit` (or `tsrs --noEmit --fast` / `TSRS_FAST=1` for adaptive checker threads and lazy caches). Keep an existing repository's `tsc --noEmit` script unless migrating.
- `--fast` can occasionally change check-order or instantiation-depth diagnostics; re-run with `--fast false` (or upstream `tsc --noEmit`) when investigating diagnostic diffs.
- `tsrs --init` is unsupported (author `tsconfig.json` directly), and TypeScript 7+ rejects removed legacy options such as `baseUrl`.
- Target strictness baseline (adopt incrementally when repo-wide churn is out of scope): `strict: true`, `noUncheckedIndexedAccess: true`, `exactOptionalPropertyTypes: true`, `useUnknownInCatchVariables: true`. Default to ESM (`import type`) unless CommonJS is required.

## Oxlint with `tsrs` (Primary) & Legacy ESLint Alignment

- Prefer `oxlint` (1.92+) + `tsrs` over `oxlint-tsgolint`: once `tsrs` is installed, Oxlint automatically uses `tsrs-lint` as its type-aware backend (no `oxlint-tsgolint` or separate `typescript` package needed; fast mode is enabled by default in lint runs, disable with `TSRS_FAST=0`). Pair with `oxfmt` when the repo uses the Oxc formatter.
- Configure in root `oxlint.config.ts` (`defineConfig`, requires Node 22.18+) or `.oxlintrc.json` via `options: { typeAware: true }` (nested configs must not set `typeAware`/`typeCheck`; CLI `--type-aware` / `--type-check` override config; keep only one config file per directory).
- `--type-check` scoping caveat: `oxlint --type-aware --type-check` shares one TypeScript analysis pass for lint and type errors, but reports type errors only for files Oxlint lints (skipping ignored files and `tsrs -b` solution builds). Keep a standalone `tsrs --noEmit` / `tsrs -b` (or `tsc --noEmit`) run when full `tsconfig` coverage is required.
- Monorepos: build dependent packages first so `.d.ts` files exist, and use `"files": []` on solution root `tsconfig.json` (never `"include": ["**/*"]`).
- Core `typescript/*` rule baseline (mirror to `@typescript-eslint/*` starting from `recommended-type-checked`, not `strict-type-checked`, only in legacy ESLint repos):
  - `typescript/no-explicit-any`
  - `typescript/no-unsafe-type-assertion` (type-aware)
  - `typescript/no-unnecessary-type-assertion` (type-aware)
  - `typescript/consistent-type-imports`: `{ prefer: "type-imports", fixStyle: "separate-type-imports", disallowTypeAnnotations: true }`
  - `typescript/switch-exhaustiveness-check` (type-aware): `{ allowDefaultCaseForExhaustiveSwitch: true, considerDefaultExhaustiveForUnions: false, requireDefaultForNonUnion: false }`

## Type-Level Tests

Reuse the repo's existing type test setup (`expectTypeOf`, `tsd`, or `.ts` fixtures checked by `tsrs --noEmit` / `tsc --noEmit`); do not add new dependencies or `ts-reset` unless requested.
