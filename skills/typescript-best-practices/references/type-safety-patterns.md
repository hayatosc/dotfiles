# Type Safety Patterns

Use this reference when eliminating `any`, removing unsafe `as` assertions, modeling complex states, or dealing with strict compiler flags.

## External Boundaries (`unknown` First)

Model data from HTTP responses, `JSON.parse`, env vars, localStorage, and untrusted third-party APIs as `unknown` until validated:

```ts
const payload: unknown = await response.json();
if (!isUser(payload)) {
  throw new Error("Invalid user payload");
}
```

Use the project's existing schema validator (Zod, Valibot, ArkType, etc.) or a small runtime type guard rather than `as User`.

## Replacing `any` & Unsafe `as`

- **Caller-dependent shape** → generics (`<T>`) with constraints (`extends`).
- **Closed set of variants** → discriminated union (`type Result = { ok: true; value: T } | { ok: false; error: Error }`).
- **Validate shape without widening literals** → `satisfies` instead of `: Type` or `as Type`:
  ```ts
  const routes = { home: "/", user: "/users/:id" } satisfies Record<string, `/${string}`>;
  ```
- **Exhaustiveness** → assign remaining branch to `never` (`const _exhaustive: never = state;`) so adding a union member fails compilation.
- **Prevent unwanted inference from a parameter** → `NoInfer<T>` (e.g., default value shouldn't widen the primary generic).

## Domain Modeling & Branded Types

- Make illegal states unrepresentable: replace loose bags of optional fields (`{ loading?: boolean; data?: T; error?: Error }`) with a discriminated union keyed by `status`.
- Use branded types (`type UserId = string & { readonly __brand: "UserId" }`) when functions take multiple primitive IDs of the same underlying type so arguments cannot be swapped silently.

## Strict Flag Pitfalls (`noUncheckedIndexedAccess` & `exactOptionalPropertyTypes`)

- **`noUncheckedIndexedAccess`**: Indexing `arr[i]` or `record[key]` yields `T | undefined`. Narrow with `const item = arr[i]; if (item === undefined) ...` or iterate with `for (const item of arr)` instead of `arr[i]!`.
- **`exactOptionalPropertyTypes`**: `{ foo?: string }` forbids `{ foo: undefined }` unless explicitly typed as `{ foo?: string | undefined }`. Omit optional keys conditionally (`...(foo !== undefined ? { foo } : {})`) rather than passing explicit `undefined`.
- **Function variance**: Prefer method-free function-property syntax (`onSelect: (id: string) => void`) in interfaces when strict contravariant parameter checking is desired (method syntax is bivariant in TypeScript).
