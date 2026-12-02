---
name: add-middleware
description: Scaffold a new HTTP middleware (e.g. CORS, request ID, timeout), wire it into the chain in main.go in the right order, and add a table-driven test. Use when the user asks for new cross-cutting request behaviour.
---

# Add a middleware

Argument: the middleware's purpose, e.g. `request-id`, `cors`, `timeout 5s`.

## Steps
1. Create `middleware/<name>.go` with the house signature:
   ```go
   func <Name>(next http.Handler) http.Handler {
       return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
           // ...
           next.ServeHTTP(w, r)
       })
   }
   ```
   Any shared state must be mutex-guarded; no locks held across `next.ServeHTTP`.
2. **Pick its position** in the chain in `main.go` (current order: Authentication → RateLimit → Logging → LB) and
   explain the choice in one line. Rules of thumb: request IDs and CORS go outermost; anything that rejects
   requests cheaply goes before RateLimit; timing/logging goes innermost.
3. **Test it**: create `middleware/<name>_test.go` using `httptest.NewRecorder` and a table of cases
   (happy path + each rejection path). Run `go test -race ./middleware/`.
4. If it touches shared state, run the `concurrency-reviewer` subagent on the diff.
5. Add one line about it to `CLAUDE.md` under Layout.
