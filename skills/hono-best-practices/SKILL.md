---
name: hono-best-practices
description: Hono routing, validation, middleware, and RPC type-inference rules. Use for Hono apps, not generic TypeScript.
---

# Hono Best Practices

- **Preserve RPC inference**: Capture chained route definitions (`const routes = app.get(...).post(...)`), mount sub-apps via `app.route()`, and `export type AppType = typeof routes` for `hc<AppType>()`. Do not detach handlers without `createFactory().createHandlers(...)`.
- **Context & Validation**: Type bindings/variables via `Hono<Env>`; consume `c.req.valid(...)` from validator middleware (`@hono/standard-validator` / project validator). In `app.request()` JSON or form tests, always set the matching `Content-Type` header or the parsed body will be empty.

## References (Load Only When Needed)

- Route composition, handler extraction, missing `hc` routes: [routing.md](references/routing.md)
- `Env` bindings/variables, `createFactory`, middleware scope/order: [context-and-middleware.md](references/context-and-middleware.md)
- Multi-target validation, shared schemas, OpenAPI: [validation-patterns.md](references/validation-patterns.md)
- Status-code RPC unions, custom `fetch`, monorepo project references: [rpc-patterns.md](references/rpc-patterns.md)
