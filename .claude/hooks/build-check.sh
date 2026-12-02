#!/usr/bin/env bash
# Stop hook: don't let Claude end its turn with a broken build.
# Exit 2 sends the error back so Claude keeps working until `go build ./...` passes.
set -uo pipefail

input="$(cat)"
# Avoid infinite loops: if we're already continuing because of this hook, let it stop.
[[ "$(printf '%s' "$input" | jq -r '.stop_hook_active // false')" == "true" ]] && exit 0

cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0

if ! out="$(go build ./... 2>&1)"; then
  echo "Build is failing — fix it before finishing:" >&2
  echo "$out" >&2
  exit 2
fi

exit 0
