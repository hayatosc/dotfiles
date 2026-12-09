# Go Concurrency

## Goroutine Lifetimes

- Before starting a goroutine, know how and when it exits and who waits for it.
- Prefer `sync.WaitGroup.Go(fn)` (Go 1.25+) or `golang.org/x/sync/errgroup` (`errgroup.WithContext`) over manual `wg.Add(1)` / `defer wg.Done()`.
- Never launch fire-and-forget goroutines inside library calls or HTTP handlers without tying them to a lifecycle manager with graceful shutdown.

## Context Propagation

- Pass `ctx context.Context` as the first parameter; never store a `context.Context` inside a struct.
- Respect `ctx.Done()` in loops, retries, and blocking sends/receives (`select { case ch <- v: case <-ctx.Done(): return ctx.Err() }`).

## Channels, Mutexes & Timers

- Use mutexes for protecting shared state; use channels for transferring ownership, coordinating work, or signaling cancellation.
- Only the sender closes a channel. Never close a channel from the receiver side or from multiple uncoordinated senders.
- In loops, avoid `time.After(d)` (allocates a timer per iteration); reuse a `time.NewTimer` with `Reset` (Go 1.23+ GC collects unstopped timers, but reusing avoids allocation churn).
- Keep critical sections small; never perform blocking I/O or call arbitrary callbacks while holding a mutex.

## Testing Concurrency

- Always run `go test -race` on concurrent packages.
- On Go 1.25+, prefer `testing/synctest` (`synctest.Test` + `synctest.Wait`) for deterministic virtual-time tests instead of `time.Sleep`.
