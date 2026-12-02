#!/usr/bin/env bash
# PreToolUse hook: block destructive or risky shell commands before they run.
# Exit 2 blocks the call and tells Claude why.
set -uo pipefail

cmd="$(jq -r '.tool_input.command // empty')"

block() { echo "Blocked by guard-bash hook: $1" >&2; exit 2; }

[[ "$cmd" =~ rm[[:space:]]+-[a-zA-Z]*r[a-zA-Z]*f|rm[[:space:]]+-[a-zA-Z]*f[a-zA-Z]*r ]] && block "recursive force delete"
[[ "$cmd" =~ git[[:space:]]+push.*(--force|-f([[:space:]]|$)) ]]                      && block "force push"
[[ "$cmd" =~ git[[:space:]]+reset[[:space:]]+--hard ]]                                   && block "hard reset discards work"
[[ "$cmd" =~ (cat|less|head|tail)[[:space:]].*\.env ]]                                   && block "reading secrets from .env"
[[ "$cmd" =~ go[[:space:]]+get ]]                                                        && block "new dependency — ask the user first (see CLAUDE.md conventions)"

exit 0
