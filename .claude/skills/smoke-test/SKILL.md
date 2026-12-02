---
name: smoke-test
description: Boot all sample backends and the gateway, hit every route, check auth rejection, load-balancer rotation and health-check failover, then shut everything down. Use after changes to routing, the load balancer, proxy, middleware or health checks.
---

# Smoke test the gateway

1. Run `.claude/skills/smoke-test/scripts/smoke.sh` from the repo root.
2. The script prints PASS/FAIL per check and exits non-zero on any failure.
3. On failure: read the logs it prints from `/tmp/gw-smoke/`, find the root cause, fix it, and re-run.
   If you changed concurrency code, run it twice; one green run isn't enough.
4. Report a compact table of checks and results.
