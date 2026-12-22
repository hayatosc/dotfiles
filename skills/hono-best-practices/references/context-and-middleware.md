## Typing the App: Bindings and Variables

Pass a generic `Env` to `new Hono<Env>()` to type environment bindings
(Cloudflare Workers secrets, D1, KV…) and context variables set by middleware:

```typescript
type Env = {
  Bindings: { DB: D1Database; API_KEY: string }
  Variables: { user: User; requestId: string }
}

const app = new Hono<Env>()
// c.env.DB        → D1Database
// c.var.user      → User (once set by middleware)
```

Middleware that sets variables should carry the same `Variables` type:

```typescript
import { createMiddleware } from 'hono/factory'

const authMiddleware = createMiddleware<{ Variables: { user: User } }>(
  async (c, next) => {
    const user = await verifyToken(c.req.header('Authorization'))
    if (!user) return c.json({ error: 'Unauthorized' }, 401)
    c.set('user', user)
    await next()
  }
)
```

## Middleware

### Priority: built-in → third-party → custom

Before writing a middleware, check whether Hono already ships one.
Re-implementing something that already exists adds maintenance burden and
often misses edge cases (timing-safe comparison, correct header casing, etc.).

**1. Built-in first.** These come with Hono at zero extra cost:

| Need | Import |
|------|--------|
| Request logging | `import { logger } from 'hono/logger'` |
| CORS | `import { cors } from 'hono/cors'` |
| JWT verification | `import { jwt } from 'hono/jwt'` |
| JWT verification against a JWKS | `import { jwk } from 'hono/jwk'` |
| CSRF protection | `import { csrf } from 'hono/csrf'` |
| Bearer token auth | `import { bearerAuth } from 'hono/bearer-auth'` |
| Basic auth | `import { basicAuth } from 'hono/basic-auth'` |
| Secure headers (CSP, HSTS…) | `import { secureHeaders } from 'hono/secure-headers'` |
| Request ID | `import { requestId } from 'hono/request-id'` |
| Combine middleware (any / all / except) | `import { some, every, except } from 'hono/combine'` |
| Response timing | `import { timing } from 'hono/timing'` |
| ETag | `import { etag } from 'hono/etag'` |
| Body size limit | `import { bodyLimit } from 'hono/body-limit'` |

```typescript
import { Hono } from 'hono'
import { logger } from 'hono/logger'
import { cors } from 'hono/cors'
import { secureHeaders } from 'hono/secure-headers'

const app = new Hono()
  .use(logger())
  .use(secureHeaders())
  .use('/api/*', cors({ origin: 'https://example.com' }))
```

**2. Third-party (`@hono/` namespace) — check before adding.**
A number of well-maintained packages live under the `@hono/` scope:
`@hono/sentry`, `@hono/prometheus`, `@hono/clerk-auth`, `@hono/oidc-auth`,
`hono-rate-limiter` (Hono ships no rate limiter), etc. Before proposing one, check:
- Is this package actively maintained?
- Does the project already have a preferred solution (e.g., an existing
  auth provider)?
- Is the added dependency worth it, or can the built-in `bearerAuth` /
  `jwt` cover the need?

Get agreement before adding a dependency the user did not name; explain the
trade-off. If the user asked for that package, add it.

**3. Custom `createMiddleware` — last resort, not first instinct.**
Write a custom middleware only when neither built-in nor third-party covers
the requirement. Use `createMiddleware` (not a raw `async (c, next)` function)
so the `Variables`/`Bindings` types are preserved:

```typescript
import { createMiddleware } from 'hono/factory'

const requestLogger = createMiddleware(async (c, next) => {
  const start = performance.now()
  await next()
  const ms = (performance.now() - start).toFixed(2)
  c.res.headers.set('X-Response-Time', `${ms}ms`)
})
```

If the built-in `logger` or `timing` middleware already covers your logging
need, use those instead of writing the above.

### Middleware execution order

Hono uses an **onion model**: middleware registered first wraps outermost.
Code before `await next()` runs on the way in (request order), code after
runs on the way out (reverse order):

```
Request → MW1 before → MW2 before → Handler → MW2 after → MW1 after → Response
```

Register global middleware before route-specific middleware:

```typescript
app
  .use(logger())                      // global
  .use('/api/*', authMiddleware)      // route-scoped
  .get('/api/me', (c) => c.json(c.var.user))
```

A middleware that neither calls `await next()` nor returns a response fails with
`Context is not finalized` (500 through `onError`). Always `await next()` unless
you are intentionally short-circuiting (e.g., returning a 401 early).

### Don't repeat logic in handlers — use `app.use()`

If the same check or setup appears in multiple handlers, pull it into
`app.use()`. Handlers should only contain the operation-specific logic.

**Common smell: same check repeated in every handler**

```typescript
// ❌ Auth check copy-pasted into every handler
app.get('/posts', async (c) => {
  const user = await verifyToken(c.req.header('Authorization'))
  if (!user) return c.json({ error: 'Unauthorized' }, 401)
  // ... fetch posts
})

app.post('/posts', async (c) => {
  const user = await verifyToken(c.req.header('Authorization'))
  if (!user) return c.json({ error: 'Unauthorized' }, 401)
  // ... create post
})

app.delete('/posts/:id', async (c) => {
  const user = await verifyToken(c.req.header('Authorization'))
  if (!user) return c.json({ error: 'Unauthorized' }, 401)
  // ... delete post
})
```

```typescript
// ✅ Register once with app.use() — handlers never touch auth again
import { createMiddleware } from 'hono/factory'

const auth = createMiddleware<{ Variables: { user: User } }>(async (c, next) => {
  const user = await verifyToken(c.req.header('Authorization'))
  if (!user) return c.json({ error: 'Unauthorized' }, 401)
  c.set('user', user)
  await next()
})

const app = new Hono()
  .use('/api/*', auth)          // applies to every /api/* route — register once
  .get('/api/posts', (c) => fetchPosts(c.var.user))
  .post('/api/posts', (c) => createPost(c.var.user, c.req.valid('json')))
  .delete('/api/posts/:id', (c) => deletePost(c.var.user, c.req.param('id')))
```

The same principle applies to any repeated setup: logging context, tenant
resolution, feature-flag gates, rate-limit checks, standard response headers.
If it appears in more than one handler, it belongs in `app.use()`.

**Route-group scoping**

Use path patterns to apply middleware only where needed:

```typescript
const app = new Hono()
  .use(logger())                     // every route
  .use(secureHeaders())              // every route
  .use('/api/*', auth)               // authenticated API only
  .use('/admin/*', auth, adminOnly)  // admin routes need both
  .get('/health', (c) => c.json({ ok: true }))  // no auth needed
```
