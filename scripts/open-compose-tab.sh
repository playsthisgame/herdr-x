#!/usr/bin/env bash
# Launcher for the `compose-tab` action (bind to e.g. prefix+shift+x): the composer in
# its own tab instead of a split. Sibling of open-compose.sh — same entrypoint, different
# placement, and no --direction (that only applies to a split).
set -uo pipefail

source "$(dirname "${BASH_SOURCE[0]:-$0}")/lib.sh"

args=(
  plugin pane open
  --plugin herdr-x
  --entrypoint composer
  --placement tab
  --focus
)

cwd="$(plugin_target_cwd)"
[ -n "$cwd" ] && args+=(--cwd "$cwd")

exec "${HERDR_BIN_PATH:-herdr}" "${args[@]}"
