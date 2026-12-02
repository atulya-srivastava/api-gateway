#!/usr/bin/env bash
# PostToolUse hook: after Claude edits a .go file, gofmt it and run go vet on its package.
# Exit 2 sends stderr back to Claude so it fixes vet errors itself.
set -uo pipefail

input="$(cat)"
file="$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty')"

[[ -z "$file" || "$file" != *.go || ! -f "$file" ]] && exit 0

gofmt -w "$file"

cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0
pkg_dir="$(dirname "$file")"

if ! out="$(go vet "$pkg_dir" 2>&1)"; then
  echo "go vet failed for $pkg_dir after editing $file:" >&2
  echo "$out" >&2
  exit 2
fi

exit 0
