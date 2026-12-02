---
name: add-route
description: Add a new routed service to the gateway — registers the route, scaffolds a sample backend with /health, and verifies it end to end. Use when the user asks to add/expose a new service or endpoint prefix.
---

# Add a route to the gateway

Arguments: `<route-prefix> <port> [<port> ...]` — e.g. `/payments 8086 8087`.
If arguments are missing, ask for the route prefix and port(s).

## Steps
1. **Check for conflicts**: read `services/routes.go` and every `backend/*/main.go`; stop and tell the user if the
   route or any port is already taken.
2. **Register the route** in `services.Routes` with one `http://localhost:<port>` entry per port.
3. **Scaffold a backend** for each port at `backend/<name>/main.go` (`<name>` = route without `/`, suffix `2`, `3`…
   for extra replicas). Follow the existing backends exactly:
   - handler for the route that logs method + path and writes `Hello from <name> service <n>`
   - `GET /health` returning 200
   - `log.Fatal(http.ListenAndServe(":<port>", nil))`
4. **Build**: `go build ./...` must pass (the hooks will also gofmt/vet).
5. **Verify**: start the new backend(s) and the gateway in the background, then
   `curl -s -H "x-api-key: secret123" localhost:8080<route>` — with 2+ replicas, call it several times and confirm
   responses rotate round-robin. Stop the processes afterwards.
6. Update the backend table in `CLAUDE.md` and the README.

Report the route, ports, and the curl output.
