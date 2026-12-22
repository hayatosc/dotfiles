---
name: hono-best-practices
description: Implement or review Hono routes, middleware, validation, and RPC typing. Use for Hono-specific behavior, v4 to v5 upgrades, or inference issues, not generic TypeScript work.
---

# Hono Best Practices

Preserve the inference chain from route definitions to the RPC client and validate external input at runtime. Follow the repository's runtime, validator, and test setup.

Examples target Hono v5. Check the installed major version first; before upgrading a v4 project or using a runtime adapter, read [v5.md](references/v5.md).

## Required Baseline

- Keep the typed result of chained route definitions (`const routes = app.get(...).post(...)`) and export `type AppType = typeof routes` for `hc<AppType>()`. Mount feature routers with `app.route()` rather than losing their inferred route types.
- Prefer inline route handlers. Before extracting handlers, read [routing.md](references/routing.md) and preserve path, validator, and middleware inference (`createFactory().createHandlers(...)`).
- Type bindings and context variables with `Hono<Env>`; ensure middleware initializes variables before handlers use them.
- Validate external input with the project's validator (`@hono/standard-validator` / project validator) and consume `c.req.valid(...)`. Set the matching `Content-Type` header in JSON/form `app.request()` tests or the parsed body will be empty.
- Register middleware in the intended scope and order. Keep authentication and error handling intact when reorganizing routes.

## Select the Relevant Reference

| Task | Reference |
|---|---|
| Route composition, handler extraction, or missing client routes | [routing.md](references/routing.md) |
| Bindings, context variables, `createFactory`, middleware scope or ordering | [context-and-middleware.md](references/context-and-middleware.md) |
| Multi-target validation, schema reuse, Content-Type pitfalls, or OpenAPI | [validation-patterns.md](references/validation-patterns.md) |
| Status-code RPC unions, client headers, or monorepo project references | [rpc-patterns.md](references/rpc-patterns.md) |
| v4 to v5 upgrade, runtime adapters, or `hono/handler` | [v5.md](references/v5.md) |

Read only the reference that resolves the current question. Check the installed version and [official Hono docs](https://hono.dev/) when an API or runtime detail is uncertain.

## Common Failure Signals

- Missing RPC routes: check whether the exported value retains the chained route type.
- Unknown context variables: check the `Env` generic and the middleware that initializes them.
- Empty JSON or form bodies: check the request's `Content-Type` header.
- Weakened path parameter inference: check detached handlers and factory boundaries.

For RPC changes, verify both server behavior and client type inference; do not introduce a new dependency or reshape unrelated routes merely to match an example.
