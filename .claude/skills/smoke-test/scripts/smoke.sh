#!/usr/bin/env bash
# End-to-end smoke test: backends + gateway, routes, auth, round-robin, failover.
set -uo pipefail

ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
LOG=/tmp/gw-smoke
KEY="x-api-key: secret123"
mkdir -p "$LOG/bin" && cd "$ROOT" || exit 1

pids=()
cleanup() { kill "${pids[@]}" 2>/dev/null; wait 2>/dev/null; }
trap cleanup EXIT

fail=0
check() { if eval "$2"; then echo "PASS  $1"; else echo "FAIL  $1"; fail=1; fi; }
get() { curl -s -o /dev/null -w '%{http_code}' "$@"; }

echo "Building..."
for b in user user2 user3 product order; do
  go build -o "$LOG/bin/$b" "./backend/$b" || exit 1
done
go build -o "$LOG/bin/gateway" . || exit 1

for b in user user2 user3 product order; do
  "$LOG/bin/$b" >"$LOG/$b.log" 2>&1 & pids+=($!)
done
sleep 1
"$LOG/bin/gateway" >"$LOG/gateway.log" 2>&1 & pids+=($!)
sleep 1

check "no api key -> 401" '[[ $(get localhost:8080/users) == 401 ]]'
for r in /users /products /orders; do
  check "GET $r -> 200" "[[ \$(get -H '$KEY' localhost:8080$r) == 200 ]]"
done

bodies="$(for i in 1 2 3 4 5 6; do curl -s -H "$KEY" localhost:8080/users; done | sort -u | wc -l)"
check "round-robin hits 3 /users replicas" '[[ $bodies -ge 3 ]]'

# Failover: kill one /users replica, wait for the 5s monitor tick, expect no 5xx.
kill "${pids[0]}" 2>/dev/null
sleep 6
codes="$(for i in 1 2 3 4 5 6; do get -H "$KEY" localhost:8080/users; echo; done | sort -u | tr '\n' ' ')"
check "failover: only 200s after a replica dies (got: $codes)" '[[ "$codes" == "200 " ]]'

echo
if [[ $fail -eq 0 ]]; then echo "ALL CHECKS PASSED"; else echo "FAILURES — logs in $LOG"; tail -n 20 "$LOG/gateway.log"; fi
exit $fail
