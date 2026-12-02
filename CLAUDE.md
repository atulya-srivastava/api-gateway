# CLAUDE.md — Go API Gateway

Project context for Claude Code. Read this before making changes.

## What this is
A from-scratch API gateway in Go (stdlib `net/http`, no framework). Request path:

```
client → Authentication → RateLimit → Logging → LoadBalancer (round-robin) → httputil.ReverseProxy → backend
```

Health checks run concurrently (one goroutine per backend, results over a buffered channel) and a background
ticker (`healthcheck.StartMonitor`, every 5s) pushes the healthy set into the load balancer via `lb.UpdateServers`.

## Layout
| Path | Responsibility |
|---|---|
| `main.go` | Wires routes → middleware chain → load balancer; starts one monitor goroutine per route |
| `services/routes.go` | `Routes map[string][]string` — route prefix → backend URLs |
| `loadbalancer/` | Thread-safe round-robin LB; caches one reverse proxy per backend |
| `proxy/` | `httputil.NewSingleHostReverseProxy` wrapper |
| `middleware/` | `auth.go` (x-api-key), `ratelimit.go` (fixed window per IP), `logging.go` |
| `healthcheck/` | `IsHealthy` (GET /health, 2s timeout), `CheckAll` (fan-out/fan-in), `StartMonitor` |
| `backend/*` | Sample backends: user :8081, user2 :8084, user3 :8085, product :8082, order :8083 |

## Commands
- Build: `go build ./...`
- Vet: `go vet ./...`
- Test: `go test -race ./...`
- Run gateway: `go run main.go` (port 8080)
- Full local smoke test: `.claude/skills/smoke-test/scripts/smoke.sh`
- Auth header for manual curl: `-H "x-api-key: secret123"`

## Conventions
- Stdlib only unless there's a strong reason; ask before adding a dependency.
- Middleware signature is always `func(next http.Handler) http.Handler`.
- Any shared mutable state must be guarded by a `sync.Mutex` (see `LoadBalancer`, rate limiter). Never hold a lock
  while doing network I/O — copy what you need, unlock, then call out (see `LoadBalancer.ServeHTTP`).
- Every goroutine needs a clear exit path or an explicit reason to live for the process lifetime.
- Backends must expose `GET /health` returning 200.
- Format with `gofmt`; the PostToolUse hook does this automatically after every edit.

## Known gaps (good next tasks)
- API key is hard-coded in `middleware/auth.go` — should come from env.
- Rate limiter is a fixed window and its `clients` map never evicts entries.
- `strings.Split(r.RemoteAddr, ":")` breaks on IPv6 — use `net.SplitHostPort`.
- No unit tests yet for `loadbalancer` and `middleware`.

## Claude Code setup in this repo
- Skills: `/add-route`, `/add-middleware`, `/smoke-test` (in `.claude/skills/`)
- Subagent: `concurrency-reviewer` (in `.claude/agents/`) — run it on any diff touching locks, goroutines or channels
- Hooks (in `.claude/settings.json`): gofmt + go vet after edits, a guard that blocks destructive shell commands,
  and a build check before Claude finishes a turn
- MCP (`.mcp.json`): GitHub (issues/PRs) and Context7 (up-to-date Go docs)
